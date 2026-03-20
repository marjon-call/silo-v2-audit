# PoC Guide — Silo Finance V2 (Sonic)

## Quick Start

Use the PoC template at `test/PoC.t.sol`. It contains minimal interfaces, all in-scope contract addresses, and a ready-to-use `test_PoC()` function.

### Build & Run

```bash
# Build (uses core profile which includes test/)
FOUNDRY_PROFILE=core forge build

# Run PoC (uses Sonic fork — falls back to public RPC if SONIC_RPC_URL not set)
FOUNDRY_PROFILE=core forge test --match-test test_PoC -vvv

# With explicit RPC
SONIC_RPC_URL="https://rpc.soniclabs.com" FOUNDRY_PROFILE=core forge test --match-test test_PoC -vvv
```

## Architecture Overview

Silo Finance V2 is a lending protocol with two modules:

### Silo Lending (silo-core)
- **Silo** — ERC4626 vault per asset, handles deposits/withdrawals/borrows/repays. Each Silo pair consists of two Silos (silo0/silo1) sharing a SiloConfig.
- **SiloConfig** — Immutable config per Silo pair. Holds LTV, liquidation thresholds, oracles, fee settings, share token addresses.
- **SiloFactory** — Creates Silo pairs via cloning. Mints ERC721 NFTs representing deployer fee rights.
- **ShareDebtToken / ShareProtectedCollateralToken** — ERC20 share tokens tracking debt and protected collateral positions. Cloned per Silo.
- **SiloHookV1** — Hook receiver implementing liquidation logic (PartialLiquidation) and gauge integration. Cloned per Silo pair.
- **InterestRateModelV2** — Singleton IRM with PID-controller-based dynamic rates.
- **SiloRouterV2** — Multicall router for batched Silo operations.

### Silo Vaults (silo-vaults)
- **SiloVault** — ERC4626 meta-vault (forked from Morpho) that allocates deposits across multiple Silo markets via supply/withdraw queues.
- **SiloVaultsFactory** — Creates SiloVault instances.
- **PublicAllocator** — Permissionless reallocation of vault funds between markets within flow caps.

## Key Contract Addresses (Sonic)

### Singletons
| Contract | Address |
|---|---|
| SiloFactory | 0x4e9dE3a64c911A37f7EB2fCb06D1e68c3cBe9203 |
| InterestRateModelV2 | 0x8509b92145Bb2645F47c6847Bb61A46bE61AE3F2 |
| SiloRouterV2 | 0xff1d0359CAd3BC603584A63D852D884BF5b17A67 |
| PublicAllocator | 0xC95149D52dA227cfeb0425ac6803086Db5A193b7 |
| SiloVaultsFactory | 0x4e125E605FDcf3B07BDE441DECf8EDAd423D5DC6 |

### Implementation Templates (used for cloning)
| Contract | Address |
|---|---|
| Silo | 0x435Ab368F5fCCcc71554f4A8ac5F5b922bC4Dc06 |
| ShareDebtToken | 0xE83fDb15b5efeD3E3D3FD2a086219c33686b7231 |
| ShareProtectedCollateralToken | 0x1a36C81756d09950AcBd1aBDC522C0DD41363353 |
| SiloHookV1 | 0x1D9289efd4424F50c9155cf8b591944B0fba0fD0 |

### Example Live Instance
| Contract | Address |
|---|---|
| SiloVault (Varlamore S) | 0xDED4aC8645619334186f28B8798e07ca354CFa0e |

### Common Sonic Tokens
| Token | Address | Decimals |
|---|---|---|
| Wrapped Sonic (wS) | 0x039e2fB66102314Ce7b64Ce5Ce3E5183bc94aD38 | 18 |

## Gotchas & Tips

1. **No proxies** — All in-scope addresses are direct deployments, no ERC1967 proxies.
2. **Cloned instances** — Silo, ShareDebtToken, ShareProtectedCollateralToken, and SiloHookV1 are implementation templates. Live instances are clones. The example vault's supply queue contains live Silo clones you can interact with.
3. **Multiple factories** — Existing Silo instances may report a different `factory()` than the in-scope SiloFactory. The in-scope factory is the latest version.
4. **Foundry profiles** — Use `FOUNDRY_PROFILE=core` for building. The `vaults` profile builds silo-vaults separately.
5. **ERC4626 rounding** — When withdrawing exact deposited amounts, use `amount - 1` or redeem by shares to avoid off-by-one reverts.
6. **Hook bitmaps** — `hookReceiverConfig()` can return 0/0 for both before/after hooks — this is valid (hooks are optional).
7. **Silo pairs** — Each SiloConfig has two Silos (silo0, silo1) with different underlying assets. Use `siloConfig.getSilos()` to discover both.

## Bug Bounty Rules

- **PoC required for ALL severities** — code only, no text explanations
- **Local forks only** — no mainnet/testnet interaction
- **Known issues excluded** — check `audits/` directory in repo
- **Rewards:** Critical $20k-$350k (10% of funds at risk), High $20k, Medium $1k
- **KYC required** for payout
- **Paid in USDC** on Ethereum
