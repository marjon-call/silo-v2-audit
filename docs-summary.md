# Silo Finance Protocol — Comprehensive Documentation Summary

## 1. Protocol Overview

Silo Finance is a **non-custodial lending primitive** that creates programmable, risk-isolated markets known as "silos." It uses a **peer-to-pool, overcollateralized** lending model. Any user with a wallet can lend or borrow in a silo in a non-custodial manner.

**Key characteristics:**
- **Permissionless deployment**: Anyone can deploy a silo market (similar to Uniswap pool creation).
- **Risk isolation**: Each silo is an independent two-asset lending market. Risk from one market does not propagate to others.
- **Live on**: Ethereum, Sonic, Arbitrum, and Avalanche.

**Users:**
- **Suppliers**: Lend tokens to earn interest.
- **Borrowers**: Borrow tokens against supplied collateral.
- **Vault Managers**: Deploy and manage meta-vaults on top of Silo markets.
- **Applications**: External protocols (yield optimizers, DEXs, etc.) can build on top.

## 2. Architecture

### Core Contract Structure
- A **Silo** (lending market) consists of **two ERC-4626 vaults** — Silo0 for token A, Silo1 for token B.
- Both vaults are unified by a single **SiloConfig** contract that stores all configuration parameters (ConfigData) for each vault independently.
- Silos are deployed via **SiloFactory** and are **immutable by default** after deployment (unless the deployer uses upgradable settings).

### ConfigData Fields (per silo vault)
From the SiloConfig, each vault stores:
- `token` — the underlying ERC-20 asset
- `silo` — the silo vault address
- `protectedShareToken` — ERC-20 for non-borrowable deposits
- `collateralShareToken` — ERC-20 for borrowable deposits
- `debtShareToken` — ERC-20R for debt
- `daoFee` — DAO fee (>0)
- `deployerFee` — deployer fee (>0)
- `solvencyOracle` — oracle for solvency calculations
- `maxLtvOracle` — oracle for max LTV calculations
- `maxLtv` — maximum loan-to-value ratio (e.g., 92% = `92 * 10^16`)
- `lt` — liquidation threshold (e.g., 96% = `96 * 10^16`)
- `liquidationTargetLtv` — target LTV after liquidation (e.g., 95% = `95 * 10^16`)
- `liquidationFee` — fee for liquidators (e.g., 1.5% = `15 * 10^15`)
- `flashloanFee` — flashloan fee (e.g., 0.1% = `1 * 10^15`)
- `hookReceiver` — address of the hook receiver contract
- `callBeforeQuote` — boolean for oracle pre-quote callback
- `interestRateModel` — address of the IRM contract

**Example values (wstETH/WETH market):**
- maxLtv = 92%, LT = 96%, liquidationTargetLtv = 95%, liquidationFee = 1.5%, flashloanFee = 0.1%

## 3. Silo Lending (Core)

### Isolated Pairs
Every silo consists of exactly **two tokens**. Silos are two-sided: Token A holders can borrow Token B and vice versa. Markets are fully isolated — tokens in one silo cannot borrow from or interact with another silo.

### Two Types of Collateral
1. **Borrowable (Collateral) Deposits**: Made available for others to borrow. Earn interest. Represented by `collateralShareToken` (ERC-20, also the ERC-4626 vault shares).
2. **Protected (Non-borrowable) Deposits**: Not available for borrowing. Do NOT earn interest. Advantage: always withdrawable even when all borrowable liquidity is utilized. Represented by `protectedShareToken` (ERC-20).

### Share Tokens (3 per silo vault)
- **Vault Shares / Collateral Share Token** (ERC-20): Represents borrowable deposits per ERC-4626 spec.
- **Protected Share Token** (ERC-20): Represents non-borrowable deposits.
- **Debt Share Token** (ERC-20R): Represents debt. Non-transferable in the standard sense.

All share tokens support hooks and notify third-party contracts about transfer operations.

### Core Operations
- **Deposit**: `SILO.deposit(assets, receiver)` — standard ERC-4626 deposit. Returns shares.
- **Withdraw**: Use `SILO.redeem(shares, receiver, owner)` rather than `withdraw(assets)` to avoid rounding issues from continuously accruing interest.
- **Borrow**: `SILO1.borrow(assets, receiver, borrower)` — borrow from the opposite silo after depositing collateral.
- **Repay**: Use `SILO.repayShares(shares, borrower)` rather than `repay(assets)` to fully close debt. Use `maxRepayShares()` to get the full debt shares and `previewRepayShares()` to estimate the asset cost.

### Borrowing Parameters
- **LTV** = Loan_value / Collateral_value (current ratio).
- **mLTV (Max LTV)**: Maximum borrowing power. Set per token per silo. E.g., 95% means you can borrow 95c per $1 collateral.
- **LT (Liquidation Threshold)**: Maximum LTV before liquidation. Always > mLTV. E.g., 97% means liquidation triggers when LTV exceeds 97%.
- **Health Factor** = 1 - (cLTV / LT). Position is liquidatable at Health Factor = 0.
- **LLTV (Liquidation LTV / liquidationTargetLtv)**: The target LTV a liquidation restores the position to. Set at deployment and immutable.

### Key Formulas
- `AvailableToBorrow = TVL - TVB - TVL_protected`
- `Utilization = TVB / (TVL - TVL_protected)`
- `HealthFactor = 1 - (cLTV / LT)`

### Reading Position Data
- `SiloLens.getDepositAPR(silo)` — current deposit APR (10^18 = 100%/year)
- `SiloLens.getBorrowAPR(silo)` — current borrow APR
- `SiloLens.getLtv(silo, user)` — user's current LTV
- `SiloLens.collateralBalanceOfUnderlying(silo, user)` — total deposits (borrowable + protected)
- `SiloLens.debtBalanceOfUnderlying(silo, user)` — total debt
- `silo.isSolvent(user)` — solvency check

## 4. Interest Rate Model

Silo markets are **IRM-agnostic** — any Interest Rate Model can be used. Three types are documented:

### Dynamic Kink with PI Controller (Default)
The primary IRM is `InterestRateModelV2.sol`, a **PI controller** (proportional-integral) with a deadband in the proportional term. Design goals:
- **Optimal equilibrium**: System reaches stable state at optimal utilization (Uopt), keeping interest rate relatively constant in that neighborhood.
- **Safety**: Utilization stays below critical level (Ucrit) even in volatile markets.
- **Attractive rates**: Interest rate drops quickly when utilization is too low (below Ulow).
- **Guaranteed minimum returns**: Small but non-zero interest rate even at low utilization.

The dynamic rate **increases every block** when utilization exceeds the optimal range, incentivizing repayments or new deposits.

### Dynamic Kink (Simpler)
Linear rate progression with utilization. Has a critical utilization threshold where rates increase rapidly.

### Fixed Rate
Constant IR at all utilization levels. Paired with fixed yield tokens like Pendle PTs.

**Audits of the dIRM**: Separately audited by Spearbit and Certora.

## 5. Liquidation

### Mechanism
- Liquidation is triggered when a position's **Health Factor reaches 0%** (LTV exceeds LT).
- The Silo Protocol does NOT perform liquidations itself — **external liquidators** execute them.
- Liquidations are always **permissionless and incentivized** via a liquidation fee.
- The liquidation module is implemented as a **hook** via `PartialLiquidation.sol` (part of the Hooks System).

### Partial vs. Full Liquidation
- **Partial liquidation** (default): Liquidator seizes a portion of collateral, sells it for debt token, repays part of debt, restoring position to the **liquidationTargetLtv** (LLTV).
- **Full liquidation**: Forced when **>90% of collateral** must be seized to restore solvency, or when partial liquidation would leave "dust."

### Process
1. Health Factor reaches 0% (position insolvent).
2. Liquidator seizes portion of collateral and sells for debt token.
3. Liquidator repays debt from proceeds and keeps the **liquidation fee** (set per market at deployment, immutable).

### Key Parameters (example wstETH/WETH)
- liquidationFee = 1.5%
- liquidationTargetLtv = 95%

## 6. Hooks System

The Hooks System provides an **extensible mechanism** for executing custom logic **before** and **after** core protocol actions. The protocol is fully functional without hooks.

### Supported Hook Points
Hooks can be attached to:
- **Deposit** (borrowable / protected)
- **Withdraw** (borrowable / protected)
- **Borrow**
- **Repay**
- **Leverage Same Asset**
- **Transition Collateral** (between protected and borrowable)
- **Switch Collateral to This Silo**
- **Flash Loan**
- **Liquidation Call**
- **Share Token Transfer** (after-action only)
- **Share Debt Token Transfer** (after-action only)

### Hook Data Encoding
Each hook receives encoded data:
- **Before hooks**: `abi.encodePacked(assets, shares, receiver, ...)` — can be used for validation (e.g., OFAC sanctions checks).
- **After hooks**: `abi.encodePacked(assets, shares, receiver, ..., actualAssets, actualShares)` — for post-action logging/integration.

Share token transfers only have **after-action hooks** (no before hook).

### Key Implementation
- `GaugeHookReceiver` is a concrete hook receiver that notifies gauges about balance changes for incentive distribution.
- The hook receiver address is stored in `SiloConfig.ConfigData.hookReceiver`.
- The liquidation module (`PartialLiquidation.sol`) is itself implemented as a hook.

## 7. Oracles

### Architecture
Each token in a silo can use **up to two oracles**:
1. **Solvency Oracle**: Used to calculate LT and check if a borrower is solvent/insolvent.
2. **MaxLTV Oracle**: Used to calculate borrowing power (how much can be borrowed).

MaxLTV is always < LT.

### Oracle Fallback Logic
- If both solvency and maxLTV oracles are set: each used for its purpose.
- If only solvency oracle is set: maxLTV calculations fall back to using the solvency oracle.
- If only maxLTV oracle is set: solvency calculations default prices to "1."
- If no oracle is set: all prices assumed "1" (for equal-price, same-decimal assets).

### Quote Function Rules
- When **both oracles are set**: Both must return prices using the same quote token with identical decimals. Larger decimal values preferred for precision.
- When **one oracle is set**: Must return price in the exact decimals of the other token (which uses no oracle).
- When **no oracle**: Equal-price assets with identical decimals.

### Available Oracle Adapters
- **Chainlink V3** — Chainlink Price Feeds
- **Uniswap V3** — TWAP prices with security checks
- **DIA** — DIA Price Feeds
- **Redstone**
- **Pyth** (via PythAggregator as underlying Chainlink feed)
- **ERC-4626** oracles (for share-price-based tokens)

### Pricing Methods
- **Market Oracles**: Aggregate price across exchanges.
- **Fundamental Oracles**: Price based on backing value (e.g., wstETH/ETH redemption ratio).
- **Reserve Oracles**: Price based on reserve balance (e.g., tBTC/BTC 1:1 redemption).

### Interface
All oracles must implement `ISiloOracle` with a `quote(amount, token)` function.

## 8. Silo Vaults

### Overview
Silo Vaults are **ERC-4626 contracts** built on top of Silo markets. They are managed by third-party vault managers who allocate deposits across multiple Silo markets to optimize yield. Anyone can deploy a vault, and deposits are **non-custodial**.

### Key Concepts

**Whitelisting**: Markets are accepted into the vault. Only whitelisted markets can receive vault liquidity. The protocol does NOT verify that added addresses are genuine Silo contracts — the manager must verify manually. This is a security-critical trust assumption.

**Supply/Deposit Queue**: The ordered list of markets into which new deposits are automatically allocated. Must be updated when markets are added/removed.

**Withdrawal Queue**: The ordered list of markets from which withdrawals draw liquidity. Default: first market is always withdrawn from first.

**Idle Market**: Automatically created with each vault. A single-asset ERC-4626 contract that:
- Only accepts deposits (no borrowing)
- Allows the vault to accept deposits even when other markets hit supply caps
- Default supply cap: unlimited
- Recommended to be enabled in the whitelist

**Supply Caps**: Maximum funds deposited into a specific market. When cap is reached, deposits redirect to other markets per the supply queue.

**Reallocation**: Movement of vault liquidity between whitelisted markets.

### Risk Model
- **Potential exposure** = determined by whitelisted markets.
- **Actual exposure** = determined by current fund allocation.
- Vaults inherit Silo's risk-isolated design at the market level but may have diversified counterparty exposure.

### Performance Fee
A percentage of interest earned by the vault, paid to the vault manager.

### Emergency Actions: Removing Markets
Three states when removing:
1. **Empty Market**: Zero deposits. Safe to remove (set cap to 0, then remove).
2. **Liquid Market**: Has deposits but sufficient liquidity. Set cap to 0, reallocate funds to another market, adjust withdrawal queue, then remove.
3. **Illiquid Market**: Has deposits with insufficient liquidity for withdrawal. **DANGER**: Removing and re-adding creates a frontrunning vulnerability where attackers can steal the re-added liquidity. Recommended: set supply cap to 0 and move to bottom of withdrawal queue instead. If removed and re-added, `acceptCap()` is a public function anyone can call, enabling frontrunning.

## 9. Vault Management

### Roles (4 roles)

| Role | Max Count | Key Permissions |
|------|-----------|----------------|
| **Owner** | 1 | Full control: transfer ownership, add/remove markets*, increase caps*, reallocate, change queues, set curator/guardian, set management fee, change timelock* |
| **Curator** | 1 | Add/remove markets*, increase caps*, reallocate, change queues, assign allocator (if owner approved for incentives) |
| **Allocator** | Unlimited | Reallocate liquidity, change supply/withdrawal queues |
| **Guardian** | 1 | **Veto-only** on: add market, change timelock, enable reward distribution |

*Asterisk = time-locked action.

### Timelocks
- Minimum: **1 day**
- Maximum: **2 weeks**
- Changing the timelock duration is itself subject to a timelock.
- Guardian can veto time-locked actions.

### Time-locked Actions
| Action | Who Can Initiate | Guardian |
|--------|-----------------|----------|
| Add market | Owner/Curator | Can veto |
| Increase supply cap | Owner/Curator | Can veto |
| Remove market | Owner/Curator | Can veto |
| Change timelock duration | Owner | Can veto |
| Enable incentive distribution | Owner (Curator if owner approved) | Can veto |

**Non-time-locked actions**: Decrease supply cap (instant), reallocate liquidity (instant), change queues (instant).

### Vault Manager Responsibilities
1. **Market Curation**: Only accept markets that pass risk review.
2. **Market Caps**: Set caps reflecting on-chain collateral liquidity, economic risk, and smart contract risk.
3. **Reallocation**: Optimize yield and minimize risky exposure.
4. **Role Assignment**: Understand and appropriately assign roles.

### Recommendations
- Owner and Curator should be **multi-sig addresses**.
- Guardian should be a trusted entity with a multi-sig.

## 10. Deployments & Addresses

### Source Code
- Monorepo: `github.com/silo-finance/silo-contracts-v2`
- Core deployments: `silo-contracts-v2/common/addresses`
- Market deployments: `silo-core/deployments/`
- Vault deployments: `silo-vaults/deployments/`

### Deployment Chains
Silo V2 is live on: **Ethereum, Sonic, Arbitrum, Avalanche**

### Market Deployment Process
1. Create Chainlink oracle config JSON for both assets.
2. Deploy oracles via `ChainlinkV3OracleDeploy.s.sol`.
3. Create silo setup JSON with market parameters.
4. Deploy silo via `SiloDeployWithHookReceiverOwner.s.sol`.
5. Verify via `VerifySilo.s.sol` (checks setup, logs oracle quotes).
6. Submit PR with verification report.

## 11. Security & Audits

### Silo V3 (Latest Core)
- **Certora**: Audit report + formal verification
- **Enigma Dark**: Audit report (May 2025)
- **Spearbit Cantina**: Audit contest (Jan 13 - Feb 10, 2025)

### Silo V2 Core
- **Certora**: Audit report (May 2025) + formal verification
- **Enigma Dark**: Audit report (May 2025)
- **Spearbit Cantina**: Audit contest (Jan 13 - Feb 10, 2025)
- **Sigma Prime**: Security assessment report

### Leverage Module
- **Certora**: Manual audit (July 2025) + formal verification (July 2025)

### Silo Vaults (4 rounds)
1. **Sigma Prime**: Early March 2025. All issues resolved.
2. **Certora**: Late March 2025. Several new issues found and fixed.
3. **Code4rena (C4)**: Finalized March 31, 2025. Previously undetected issues found and fixed.
4. **Certora Review**: April 27, 2025. Confirmed all fixes correct, formal verification rules upheld.

### Dynamic IRM
- **Spearbit**: Audit report
- **Certora**: Audit report

### SILOv2 Token
- Dedicated audit report

### Known Risks
- **Smart Contract Risk**: Contracts may contain undiscovered vulnerabilities.
- **Collateral Risk**: Permissionless markets mean any ERC-20 can be used; token contracts may be exploited.
- **Oracle Risk**: Third-party oracle failures can cause unexpected liquidations or undercollateralized borrowing.
- **Liquidation Risk**: Positions exceeding LT are subject to collateral seizure.
- **Bad Debt Risk**: If above risks materialize, lenders may not be able to withdraw full deposits.
- **Vault Frontrunning Risk**: Re-adding a removed illiquid market enables attackers to frontrun `acceptCap()` and steal deposited liquidity.

## 12. Tokenomics

### $SILO Token
- **Max circulating supply**: 1,000,000,000 (1 billion)
- All tokens fully vested and circulating except Community Treasury allocation.
- Can be staked for xSILO.
- Token migration occurred from old SILO to new SILOv2 token (migration on Ethereum mainnet, bridgeable via Chainlink Transporter).

**Contract addresses:**
| Network | Address |
|---------|---------|
| Ethereum | `0xF0B2dd79324A66d2108C961d680F7616E1486bB0` |
| Sonic | `0xb098AFC30FCE67f1926e735Db6fDadFE433E61db` |
| Arbitrum | `0x09f569af991c730cae05a392bae6490558ef2214` |

### Community Treasury
- **410,000,000 SILO** (41% of supply) — controlled by SiloDAO (xSILO holders).
- Ratified allocations: Vault Managers (71.4M), xSILO Stakers (15M), Silo Gauges (35M).

### xSILO
xSILO is the **reward and governance token**. It is a liquid staking derivative of SILO, implemented as an ERC-4626 contract.

**Staking**: Users stake SILO to receive xSILO. Amount determined by the **Index Ratio** (xSILO:SILO ratio, increases over time as yield accrues).

**Redemption**: xSILO redeemed for SILO over a variable vesting period:
- **Redemption Factor**: Ranges from **0.5** (instant redemption) to **1.0** (6-month vesting).
- Increases linearly. E.g., 4.5-month vesting = 0.75 factor.
- Formula: `SILO received = xSILO * IndexRatio * RedemptionFactor`
- Instant swap on DEX (e.g., Uniswap) takes ~50% discount.

**Revenue Distribution** (as of September 1, 2025):
- xSILO holders receive revenue payouts in **USDC** (previously SILO).
- On Sonic: continuous claims via dashboard.
- On other chains: monthly distribution to wallets.

**Rewards Module**:
- **50% of protocol revenue** used for SILO buybacks from open market, distributed to xSILO staking contract (increases Index Ratio).
- **Early redemption penalties**: Unclaimed SILO from early redeemers redistributed to xSILO holders.

**xSILO Addresses:**
| Network | Address |
|---------|---------|
| Ethereum | `0xdd4c6fd31ccf66e250790643947675153c221a91` |
| Sonic | `0x4451765739b2d7bce5f8bc95beaf966c45e1dcc9` |
| Arbitrum | `0xf3775f959bc64923bd809085299dbc984d3e6c8a` |
| Avalanche | `0xbB4287da728532C78bAF246B12A10be3ace2Dc70` |

**Cross-chain**: xSILO minted on Sonic, bridgeable to Ethereum, Arbitrum, Avalanche via Chainlink Transporter.

### Incentive Gauges
- A gauge allocates rewards to a **single share token**.
- Each market's SiloConfig supports up to **6 gauges** total (3 per silo — one per share token type: collateral, protected, debt).
- Gauge owner can create **unlimited incentive programs**, each defined by: reward token, emission rate, distribution end date.
- Gauge owner can withdraw all deposited funds at any time via `rescue()` function.
- Current gauges support **18-decimal reward tokens** only.
- Programs identified by unique string name. To deactivate, set emission rate to zero.
- Enabling incentive distribution in a vault is a **time-locked action**.

### Silo Points (Sonic Rewards Program)
- **Base Points**: 1 point per $1 deposited/day, 0.5 per $1 borrowed/day.
- **Multipliers**: 2x-3x on specific markets for deposits/borrows.
- Non-borrowable deposits do NOT earn points unless used as collateral for material borrows.
- 90% of Silo's Sonic Gems share distributed pro-rata to Silo Point holders.

---

## Key Audit Focus Areas

Based on the documentation, priority areas for security review include:

1. **Hook system** — `PartialLiquidation.sol` as a hook receiver; hook data encoding/decoding; reentrancy through hooks
2. **Oracle fallback logic** — price manipulation vectors when oracles are partially configured
3. **Vault frontrunning** — `acceptCap()` is public and can be frontrun when re-adding removed illiquid markets
4. **Share token rounding** — ERC4626 deposit/withdraw rounding behavior across all three share token types
5. **Permissionless market deployment** — no validation that vault-added addresses are genuine Silo contracts
6. **Gauge `rescue()` function** — allows full fund withdrawal by gauge owner
7. **Cross-silo reentrancy** — `CrossReentrancyGuard` protecting operations across paired silos
8. **Interest accrual precision** — `Fractions` struct storing sub-token interest/revenue remainders
9. **Debt token transfers** — `onDebtTransfer` collateral silo inheritance logic
10. **Flash loan interactions** — flash loan fee enforcement and callback safety
