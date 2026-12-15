// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @title HuizhiEscrow
 * @notice 物流里程碑驱动的零后门托管合约（含清关顺延、争议锁定与非标准 ERC-20 兼容）：
 *         1. 零管理员提币后门：资金任何情况下只能流向既定 seller 或原路退回 buyer
 *         2. 妥投后才启动冷静期；争议态（DISPUTED）锁定买家超时自提，防清关延误白嫖
 */
contract HuizhiEscrow {
    enum State { NONE, LOCKED, IN_TRANSIT, DELIVERED_COOLING, DISPUTED, RELEASED, REFUNDED }

    struct Order {
        address buyer;
        address seller;
        address token;
        uint256 amount;
        uint64 transitDeadline;
        uint64 coolingSeconds;
        uint64 releaseAfter;
        uint8 extensionCount;
        bytes32 trackingHash;
        State state;
    }

    address public immutable multisigGuardian;
    address public immutable oracleOperator;
    bool public paused;
    uint256 private lockedReentrancy = 1;

    mapping(bytes32 => Order) public orders;

    event OrderLocked(bytes32 indexed orderId, address indexed buyer, address indexed seller, address token, uint256 amount, uint64 transitDeadline, uint64 coolingSeconds);
    event OrderInTransit(bytes32 indexed orderId, bytes32 trackingHash);
    event TransitDeadlineExtended(bytes32 indexed orderId, uint64 newTransitDeadline);
    event OrderDelivered(bytes32 indexed orderId, bytes32 deliveryProofHash, uint64 releaseAfter);
    event OrderDisputed(bytes32 indexed orderId, bytes32 reasonHash);
    event DisputeResolved(bytes32 indexed orderId, uint256 sellerAmount, uint256 buyerAmount);
    event OrderReleased(bytes32 indexed orderId, address indexed seller, uint256 amount);
    event OrderRefunded(bytes32 indexed orderId, address indexed buyer, uint256 amount, string reason);
    event EmergencyPaused(bool paused);

    modifier nonReentrant() {
        require(lockedReentrancy == 1, "REENTRANCY");
        lockedReentrancy = 2;
        _;
        lockedReentrancy = 1;
    }

    modifier onlyGuardian() {
        require(msg.sender == multisigGuardian, "ONLY_MULTISIG_GUARDIAN");
        _;
    }

    modifier onlyOperatorOrGuardian() {
        require(msg.sender == oracleOperator || msg.sender == multisigGuardian, "UNAUTHORIZED");
        _;
    }

    modifier whenNotPaused() {
        require(!paused, "CONTRACT_PAUSED");
        _;
    }

    constructor(address _multisigGuardian, address _oracleOperator) {
        require(_multisigGuardian != address(0) && _oracleOperator != address(0), "ZERO_ADDR");
        multisigGuardian = _multisigGuardian;
        oracleOperator = _oracleOperator;
    }

    function _safeTransfer(address token, address to, uint256 value) internal {
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, value));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "SAFE_TRANSFER_FAILED");
    }

    function _safeTransferFrom(address token, address from, address to, uint256 value) internal {
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, to, value));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "SAFE_TRANSFER_FROM_FAILED");
    }

    function setPaused(bool _paused) external onlyGuardian {
        paused = _paused;
        emit EmergencyPaused(_paused);
    }

    function lockOrder(
        bytes32 orderId,
        address seller,
        address token,
        uint256 amount,
        uint64 maxTransitSeconds,
        uint64 coolingSeconds
    ) external whenNotPaused nonReentrant {
        require(orders[orderId].state == State.NONE, "ORDER_EXISTS");
        require(seller != address(0) && seller != msg.sender, "INVALID_SELLER");
        require(token != address(0) && amount > 0, "INVALID_AMOUNT");
        require(maxTransitSeconds >= 1 days && maxTransitSeconds <= 120 days, "INVALID_TRANSIT_WINDOW");
        require(coolingSeconds <= 30 days, "COOLING_TOO_LONG");

        uint64 deadline = uint64(block.timestamp) + maxTransitSeconds;
        orders[orderId] = Order({
            buyer: msg.sender,
            seller: seller,
            token: token,
            amount: amount,
            transitDeadline: deadline,
            coolingSeconds: coolingSeconds,
            releaseAfter: 0,
            extensionCount: 0,
            trackingHash: bytes32(0),
            state: State.LOCKED
        });

        _safeTransferFrom(token, msg.sender, address(this), amount);
        emit OrderLocked(orderId, msg.sender, seller, token, amount, deadline, coolingSeconds);
    }

    function markInTransit(bytes32 orderId, bytes32 trackingHash) external whenNotPaused onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(o.state == State.LOCKED, "NOT_LOCKED");
        require(trackingHash != bytes32(0), "EMPTY_TRACKING_HASH");

        o.state = State.IN_TRANSIT;
        o.trackingHash = trackingHash;
        emit OrderInTransit(orderId, trackingHash);
    }

    // 海关清关延误时凭在途证据最多允许顺延 1 次（上限 30 天）
    function extendTransitDeadline(bytes32 orderId, uint64 extraSeconds) external whenNotPaused onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(o.state == State.IN_TRANSIT, "NOT_IN_TRANSIT");
        require(o.extensionCount == 0, "ALREADY_EXTENDED");
        require(extraSeconds >= 1 days && extraSeconds <= 30 days, "INVALID_EXTENSION");

        o.extensionCount = 1;
        o.transitDeadline += extraSeconds;
        emit TransitDeadlineExtended(orderId, o.transitDeadline);
    }

    function confirmDelivered(bytes32 orderId, bytes32 deliveryProofHash) external whenNotPaused onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(o.state == State.LOCKED || o.state == State.IN_TRANSIT, "INVALID_STATE_FOR_DELIVERY");

        o.state = State.DELIVERED_COOLING;
        o.releaseAfter = uint64(block.timestamp) + o.coolingSeconds;
        emit OrderDelivered(orderId, deliveryProofHash, o.releaseAfter);
    }

    // 争议冻结：锁定买家超时自提，防止清关期间抢跑退钱白嫖
    function raiseDispute(bytes32 orderId, bytes32 reasonHash) external onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(
            o.state == State.LOCKED || o.state == State.IN_TRANSIT || o.state == State.DELIVERED_COOLING,
            "CANNOT_DISPUTE"
        );
        o.state = State.DISPUTED;
        emit OrderDisputed(orderId, reasonHash);
    }

    // 有限仲裁：严格按比例分配给原订单 buyer 与 seller，零第三方/平台提取权限
    function resolveDispute(bytes32 orderId, uint256 sellerAmount, uint256 buyerAmount) external nonReentrant onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(o.state == State.DISPUTED, "NOT_DISPUTED");
        require(sellerAmount + buyerAmount == o.amount, "AMOUNT_MISMATCH");

        o.state = sellerAmount > 0 ? State.RELEASED : State.REFUNDED;
        if (sellerAmount > 0) _safeTransfer(o.token, o.seller, sellerAmount);
        if (buyerAmount > 0) _safeTransfer(o.token, o.buyer, buyerAmount);
        emit DisputeResolved(orderId, sellerAmount, buyerAmount);
    }

    function releaseToSeller(bytes32 orderId) external whenNotPaused nonReentrant onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(o.state == State.DELIVERED_COOLING, "NOT_DELIVERED");
        require(block.timestamp >= o.releaseAfter, "COOLING_PERIOD_ACTIVE");

        o.state = State.RELEASED;
        _safeTransfer(o.token, o.seller, o.amount);
        emit OrderReleased(orderId, o.seller, o.amount);
    }

    function refundToBuyer(bytes32 orderId) external nonReentrant onlyOperatorOrGuardian {
        Order storage o = orders[orderId];
        require(
            o.state == State.LOCKED || o.state == State.IN_TRANSIT || o.state == State.DELIVERED_COOLING || o.state == State.DISPUTED,
            "CANNOT_REFUND"
        );

        o.state = State.REFUNDED;
        _safeTransfer(o.token, o.buyer, o.amount);
        emit OrderRefunded(orderId, o.buyer, o.amount, "OPERATOR_OR_GUARDIAN_REFUND");
    }

    function claimTransitTimeoutRefund(bytes32 orderId) external nonReentrant {
        Order storage o = orders[orderId];
        require(msg.sender == o.buyer, "ONLY_BUYER");
        require(o.state == State.LOCKED || o.state == State.IN_TRANSIT, "DISPUTED_OR_NOT_IN_TRANSIT");
        require(block.timestamp > o.transitDeadline, "TRANSIT_WINDOW_ACTIVE");

        o.state = State.REFUNDED;
        _safeTransfer(o.token, o.buyer, o.amount);
        emit OrderRefunded(orderId, o.buyer, o.amount, "TRANSIT_TIMEOUT_BUYER_CLAIM");
    }
}
