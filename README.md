# Huizhi Settlement Bridge (HSB) — Celo B2B Stablecoin Escrow & Compliance SDK

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Network: Celo Mainnet](https://img.shields.io/badge/Celo-Mainnet%20Verified-35D07F)](https://celoscan.io/address/0x8841fBF36Fe3D8E38D00BbD00E092Bfff01F6dD8)

**Huizhi Settlement Bridge (HSB)** is a non-custodial, milestone-based B2B stablecoin settlement and compliance layer built on **Celo** to connect Asian export supply chains (Hong Kong / APAC) with global and emerging-market merchants and importers.

> **Strict Non-Custodial Design:** HuizhiPay never pools merchant funds and holds zero admin withdrawal backdoors. All conditional B2B trade settlements are locked in verified on-chain escrow contracts secured by a 2-of-2 Safe hardware multisig guardian.

## Verifiable On-Chain Deployments (Live on Mainnet)

| Network | Contract / Role | Address | Verification & Status |
| :--- | :--- | :--- | :--- |
| **Celo Mainnet** (`42220`) | `HuizhiEscrow.sol` (Active) | `0x8841fBF36Fe3D8E38D00BbD00E092Bfff01F6dD8` | [View on Celoscan](https://celoscan.io/address/0x8841fBF36Fe3D8E38D00BbD00E092Bfff01F6dD8#code) |
| **Celo Mainnet** (`42220`) | Safe 2-of-2 Guardian | `0x60AFBF0Fd71A6561cD331Abda53d1655bda8715c` | Multisig Dispute Guardian (`multisigGuardian`) |
| **Celo Mainnet** (`42220`) | Oracle Operator (Active) | `0x7B935139D6966eaeA86eEB77CC95781C5156E7F8` | Logistics Milestone Updater (`oracleOperator`) |
| **Celo Mainnet** (`42220`) | Active Deploy Transaction | `0x54c8705e...8573eeb` | [View Deploy Tx](https://celoscan.io/tx/0x54c8705e52904d87cb8577862d2af457de1963284e49d55697c3300ac8573eeb) |
| **Polygon / Arbitrum / Base** | `HuizhiEscrowFactory.sol` | `0xbB68bac5d3CC27A3419eEbf60B27d0ceB81A10Fd` | Multi-chain verified 1-to-1 factory |

### Verified Celo Mainnet Live E2E Settlement Proof
* **Asset:** Native Celo USDC (`0xcebA9300f2b948710d2653dD7B07f33A8B32118C`)
* **Verified Order ID:** `0x6875697a68695f6d61696e6e65745f746573745f303030303030303030303031` *(executed on initial v1 deployment `0xf9127A8753f6250C654E3732deF107990f58f26d`, subsequently rotated to `0x8841fBF36Fe3D8E38D00BbD00E092Bfff01F6dD8` during routine operator key rotation)*
* **Completed Lifecycle:** `approve` -> `lockOrder` -> `markInTransit` -> `confirmDelivered` -> `releaseToSeller` (Final state: `5 / RELEASED`)
* **Dispute Resolution Proof:** Full `DISPUTED` lock & proportional split settlement verified on Celo Sepolia (`11142220`).

## Roadmap (Prezenti Season 3 — Anchor Pool)
* **Milestone 1 (Weeks 1–4):** Open-source TypeScript SDK (`@huizhipay/celo-escrow-sdk`), MiniPay checkout deep-links, stablecoin gas fee abstraction, and OFAC/KYT pre-screening hooks.
* **Milestone 2 (Weeks 5–10):** Onboard initial APAC–MEA B2B pilot merchants on Celo Mainnet with compliant stablecoin settlement and automated milestone verification.
* **Milestone 3 (Weeks 11–14):** Expand licensed off-ramp corridors, publish automated compliance & invoice audit tools, and release Celo developer integration guides.

## Organization & Links
* **Organization:** Huizhi Technology (Hong Kong) Limited
* **Website:** https://www.huizhipay.com
* **Repository:** https://github.com/Paullaw102/huizhi-celo-settlement-sdk
* **License:** MIT
