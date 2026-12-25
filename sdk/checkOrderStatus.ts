import { ethers } from "ethers";

const CELO_MAINNET_RPC = process.env.CELO_MAINNET_RPC_URL || "https://forno.celo.org";
const ESCROW_CONTRACT_ADDRESS =
  process.env.CELO_ESCROW_CONTRACT_ADDRESS || "0x8841fBF36Fe3D8E38D00BbD00E092Bfff01F6dD8";
const DEFAULT_ORDER_ID =
  "0x6875697a68695f6d61696e6e65745f746573745f303030303030303030303031";

const STATE_LABELS: Record<number, string> = {
  0: "NONE",
  1: "LOCKED",
  2: "IN_TRANSIT",
  3: "DELIVERED_COOLING",
  4: "DISPUTED",
  5: "RELEASED",
  6: "REFUNDED",
};

const ESCROW_READ_ABI = [
  "function paused() view returns (bool)",
  "function multisigGuardian() view returns (address)",
  "function oracleOperator() view returns (address)",
  "function orders(bytes32 orderId) view returns (address buyer, address seller, address token, uint256 amount, uint64 transitDeadline, uint64 coolingSeconds, uint64 releaseAfter, uint8 extensionCount, bytes32 trackingHash, uint8 state)",
];

const ERC20_META_ABI = [
  "function symbol() view returns (string)",
  "function decimals() view returns (uint8)",
];

export async function inspectCeloEscrowOrder(orderId: string = DEFAULT_ORDER_ID) {
  const provider = new ethers.JsonRpcProvider(CELO_MAINNET_RPC);
  const escrow = new ethers.Contract(ESCROW_CONTRACT_ADDRESS, ESCROW_READ_ABI, provider);

  const [paused, guardian, operator, order] = await Promise.all([
    escrow.paused(),
    escrow.multisigGuardian(),
    escrow.oracleOperator(),
    escrow.orders(orderId),
  ]);

  let tokenSymbol = order.token;
  let tokenDecimals = 6;
  if (order.token !== ethers.ZeroAddress) {
    try {
      const tokenContract = new ethers.Contract(order.token, ERC20_META_ABI, provider);
      const [sym, dec] = await Promise.all([tokenContract.symbol(), tokenContract.decimals()]);
      tokenSymbol = sym;
      tokenDecimals = Number(dec);
    } catch {
      // Fallback to raw token address and default decimals on transient RPC errors
    }
  }

  const stateCode = Number(order.state);

  return {
    network: "Celo Mainnet (42220)",
    escrowContract: ESCROW_CONTRACT_ADDRESS,
    multisigGuardian: guardian,
    oracleOperator: operator,
    paused: Boolean(paused),
    orderId,
    buyer: order.buyer,
    seller: order.seller,
    tokenAddress: order.token,
    tokenSymbol,
    formattedAmount:
      order.token !== ethers.ZeroAddress
        ? ethers.formatUnits(order.amount, tokenDecimals)
        : order.amount.toString(),
    rawAmount: order.amount.toString(),
    transitDeadline: Number(order.transitDeadline),
    coolingSeconds: Number(order.coolingSeconds),
    releaseAfter: Number(order.releaseAfter),
    extensionCount: Number(order.extensionCount),
    trackingHash: order.trackingHash,
    stateCode,
    stateLabel: STATE_LABELS[stateCode] ?? `UNKNOWN_${stateCode}`,
  };
}

if (require.main === module) {
  const targetOrderId = process.argv[2] || process.env.ORDER_ID || DEFAULT_ORDER_ID;
  inspectCeloEscrowOrder(targetOrderId)
    .then((result) => {
      console.log(JSON.stringify(result, null, 2));
    })
    .catch((err) => {
      console.error("Failed to query Celo escrow order:", err?.message || err);
      process.exit(1);
    });
}
