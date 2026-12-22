# Huizhi Settlement Bridge (HSB) — Celo B2B Stablecoin Escrow & Compliance SDK



- **Web**: https://www.huizhipay.com
- **Core Rails**: Deterministic CREATE2 split contracts, KYT/AML hooks, and multi-rail off-ramp orchestration
- **Boundaries**: Software middleware only — no fund custody, no pooled balances, no private-key hosting

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Network: Celo Mainnet](https://img.shields.io/badge/Celo-Mainnet%20Verified-35D07F)](https://celoscan.io/address/0xf9127A8753f6250C654E3732deF107990f58f26d)

# HuizhiPay Engineering

Non-custodial B2B payment routing, EMV 3DS2 risk orchestration, and micro-batch settlement SDKs for underserved SMEs across Asia, Africa, and emerging corridors.

**Huizhi Settlement Bridge (HSB)** is a non-custodial, milestone-based B2B stablecoin settlement and compliance layer built on **Celo** to connect Asian export supply chains (Hong Kong / APAC) with African merchants and importers (starting with South Africa ZAR, Nigeria NGN, and Kenya KES).

> **Strict Non-Custodial Design:** HuizhiPay never pools merchant funds and holds zero admin withdrawal backdoors. All conditional B2B trade settlements are locked in verified on-chain escrow contracts secured by a 2-of-2 Safe hardware multisig guardian.

## Verifiable On-Chain Deployments (Live on Mainnet)

| Network | Contract | Address | Verification & Role |
| :--- | :--- | :--- | :--- |
| **Celo Mainnet** (`42220`) | `HuizhiEscrow.sol` | `0xf9127A8753f6250C654E3732deF107990f58f26d` | [Verified on Celoscan](https://celoscan.io/address/0xf9127A8753f6250C654E3732deF107990f58f26d#code) |
| **Celo Mainnet** (`42220`) | Safe 2-of-2 Guardian | `0x60AFBF0Fd71A6561cD331Abda53d1655bda8715c` | Multisig Dispute Guardian (`multisigGuardian`) |
| **Celo Mainnet** (`42220`) | Oracle Operator | `0x103f4444176C62B30e12db384e9fCE86be28C5fe` | Logistics Milestone Updater (`oracleOperator`) |
| **Celo Mainnet** (`42220`) | Deploy Transaction | `0x8bea0ff4...541534f` | [View Deploy Tx](https://celoscan.io/tx/0x8bea0ff4e6b2da56d94b0e0dfe8f0aca26143f01946483ec6d92cb0c9541534f) |
| **Polygon / Arbitrum / Base** | `HuizhiEscrowFactory.sol` | `0xbB68bac5d3CC27A3419eEbf60B27d0ceB81A10Fd` | Multi-chain verified 1-to-1 factory |

### Verified Celo Mainnet Live E2E Settlement Proof
* **Asset:** Native Celo USDC (`0xcebA9300f2b948710d2653dD7B07f33A8B32118C`)
* **Verified Order ID:** `0x6875697a68695f6d61696e6e65745f746573745f303030303030303030303031`
* **Completed Lifecycle:** `approve` -> `lockOrder` -> `markInTransit` -> `confirmDelivered` -> `releaseToSeller` (Final state: `5 / RELEASED`)
* **Dispute Resolution Proof:** Full `DISPUTED` lock & proportional split settlement verified on Celo Sepolia (`11142220`).

## Roadmap (Prezenti Season 3 — Anchor Pool)
* **Milestone 1 (Weeks 1–4):** Open-source TypeScript SDK (`@huizhipay/celo-escrow-sdk`), MiniPay checkout deep-links, stablecoin gas fee abstraction, and OFAC/KYT pre-screening hooks.
* **Milestone 2 (Weeks 5–10):** Integrate South Africa (ZAR) licensed local on/off-ramp rails and onboard initial Asia–Africa B2B pilot merchants on Celo Mainnet.
* **Milestone 3 (Weeks 11–14):** Expand to NGN/KES corridors, publish automated compliance & invoice audit tools, and release Celo developer integration guides.

## Organization & Links
* **Organization:** Hongkong huizhi Technology Development Limited
* **Website:** https://www.huizhipay.com
* **Repository:** https://github.com/Paullaw102/huizhi-celo-settlement-sdk
* **License:** MIT
