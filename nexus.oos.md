# Out of Scope

## Known Issues / Accepted Risks

- **All publicly disclosed audit findings:** Issues from audit reports in the `audits/` directory (updated December 31, 2025) are considered known issues and excluded from the bounty.
- **Known issues documented in KnownIssues.md:** All items listed in `KnownIssues.md` in the repo root are accepted risks.

## In-Scope Impacts (Smart Contracts Only)

Only the following attack impacts are eligible:

**Critical ($20,000 - $350,000):**
- Direct theft of any user funds, whether at-rest or in-motion, other than unclaimed yield
- Permanent freezing of funds
- Protocol insolvency
- Unauthorized minting of NFTs

**High ($20,000):**
- Theft of unclaimed yield
- Permanent freezing of unclaimed yield
- Temporary freezing of funds
- Temporary freezing of unclaimed royalties/yield
- Temporary freezing of NFTs

**Medium ($1,000):**
- Smart contract unable to operate due to lack of token funds
- Block stuffing for profit
- Griefing (e.g., no profit motive for an attacker, but damage to the users or the protocol)
- Theft of gas
- Unbounded gas consumption
- MEV

## Out of Scope: Everything Else

Any impact or vulnerability type not listed above is out of scope, including but not limited to:

- Governance / centralization / admin key risks
- Third-party / external protocol issues (OpenZeppelin, Chainlink, Uniswap, Morpho Blue dependencies)
- Pricing oracle manipulation via third-party oracle contracts
- Denial of service without fund impact
- Gas optimization issues
- Informational / best practice findings
- Front-running / sandwich attacks that don't result in direct fund theft
- Issues requiring access to privileged roles (owner, guardian, curator, allocator, DAO)
- Vulnerabilities only exploitable on testnets or requiring mainnet state manipulation beyond forking
- Attacks on contracts not listed in the Immunefi scope (e.g., SiloConfig, SiloDeployer, SiloLens, leverage contracts, incentives contracts)
- Issues in gitmodules / vendored dependencies (forge-std, OpenZeppelin, etc.)

## Program Rules

- PoC required for all severities — code only, no text explanations
- Testing on local forks only (no mainnet/testnet interaction)
- For upgradeable/pausable contracts, only the initial attack is considered for reward calculation
- For non-upgradeable contracts, cumulative impact is assessed up to maximum reward
- KYC required for payout processing
- Rewards paid in USDC on Ethereum
- Responsible disclosure required (Category 3 — approval needed before public disclosure)
- Bug bounty platform: [Immunefi — Silo Finance V2](https://immunefi.com/bug-bounty/silofinance-v2/information/)
- Bounty range: $1,000 (Medium) — $350,000 (Critical)
