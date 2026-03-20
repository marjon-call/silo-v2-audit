# Silo Finance V2 — Security Review

Monorepo for Silo V2 smart contracts. Cloned from [silo-finance/silo-contracts-v2](https://github.com/silo-finance/silo-contracts-v2) (develop branch).

**Chain:** Sonic (chain ID 146)

## Build

```bash
git submodule update --init --recursive
FOUNDRY_PROFILE=core forge build
FOUNDRY_PROFILE=vaults forge build
```

## Run PoC Tests

```bash
FOUNDRY_PROFILE=core forge test --match-test test_PoC -vvv
```

## Key Files

- `nexus.scope.md` — All in-scope source files
- `poc.md` — PoC writing guide with addresses and architecture notes
- `test/PoC.t.sol` — PoC test template (Sonic fork)
- `KnownIssues.md` — Known issues (excluded from bounty)
- `audits/` — Prior audit reports (excluded from bounty)

## Bug Bounty

Immunefi: https://immunefi.com/bug-bounty/silofinance-v2/information/

## License

BUSL-1.1 with exceptions for libraries, hooks (GPL), and interfaces (MIT). See [LICENSE](./LICENSE).
