# Rounding / Share Inflation Lab

The "first depositor" (ERC-4626 inflation) attack on a share-based vault.

- `src/VulnerableVault.sol`  shares round down, can be 0, price can be inflated by a raw token transfer
- `src/FixedVault.sol`       virtual shares/assets offset + `require(minted > 0)`
- `src/MockToken.sol`        tiny ERC20 for tests (open `mint`, mock only)
- `test/Rounding.t.sol`      4 tests: exploit works, fix resists it, normal roundtrip, dust rejected

## Run

    git init
    forge install foundry-rs/forge-std
    forge test -vvvv

## The attack (numbers in the test)
1. Attacker deposits 1 wei -> receives 1 share. (supply = 1, assets = 1)
2. Attacker transfers 10 tokens DIRECTLY to the vault. (supply = 1, assets = 10e18 + 1). No shares minted, but each share is now "worth" ~10 tokens.
3. Victim deposits 10 tokens: shares = 10e18 * 1 / (10e18 + 1) = 0.99999... -> rounds DOWN to 0.
4. Victim holds 0 shares. Attacker redeems 1 share = 100% of the vault = 20e18 + 1.

## Why the fix works
`shares = assets * (supply + 1e6) / (totalAssets + 1)` starts the share price with "virtual" shares,
so the attacker's donation is split with a large pool of virtual shares and costs them far more than they can win.
In the test the attacker ends with ~5 tokens after donating 10, and the victim gets back ~10.

## Exercises
1. Run with `-vvvv` and read the share math in the trace.
2. In `FixedVault`, delete only `require(minted > 0)`. Does the attack work? Delete only the virtual offset instead. Which defense matters more?
3. Change `VIRTUAL_SHARES` to 1 and re-run. At what donation size does the attacker start to profit?
4. Write a fuzz test: random deposit amounts and one donation, assert a depositor never receives less than 99% of their deposit back.
5. Rounding direction: which function should round up and which should round down so the vault never loses money to a depositor? Write it as a rule, then check OpenZeppelin's ERC4626 against your rule.

For learning and your own testing only.
