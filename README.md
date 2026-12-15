# Solidity Security Labs

[![CI](https://github.com/ErenYeager1836/solidity-security-labs/actions/workflows/test.yml/badge.svg)](https://github.com/ErenYeager1836/solidity-security-labs/actions/workflows/test.yml)

Small, runnable [Foundry](https://book.getfoundry.sh/) labs that each show one classic smart contract
vulnerability: a deliberately vulnerable contract, a working exploit, a fix, and tests proving both.

> **All vulnerable contracts here are intentionally insecure teaching examples that I wrote.**
> They are not findings in any real project. Never run exploits against contracts you don't have
> permission to test.

| Lab | Bug class | Vulnerable | Fix |
|---|---|---|---|
| [01-reentrancy](labs/01-reentrancy) | Reentrancy | `VulnerableBank` | checks-effects-interactions + lock |
| [02-access-control](labs/02-access-control) | Missing access check, `tx.origin` auth | `VulnerableVault`, `TxOriginWallet` | `onlyOwner`, `msg.sender` |
| [03-rounding](labs/03-rounding) | Share inflation / first-depositor (ERC-4626 style) | `VulnerableVault` | virtual shares + zero-share check |
| [04-signature-replay](labs/04-signature-replay) | Signature replay, cross-contract replay, `ecrecover` returning zero, malleability | `VulnerableVoucher` | EIP-712 domain + nonce + deadline + low-s check |

Each lab has its own README with a step-by-step explanation of the attack and a set of exercises.

## How the fixes are tested

Every lab has unit tests that run the exploit against the vulnerable contract and show it failing against the fix.
On top of those, each fix is checked with properties that must hold for any input:

| Lab | Property test | What it asserts |
|---|---|---|
| 01 | `BankInvariant.t.sol` (invariant, handler with a reentrant attacker) | the bank's ETH equals the sum of balances, and deposits minus withdrawals is conserved, across random call sequences. Pointed at `VulnerableBank`, both invariants break. |
| 02 | `AccessControlFuzz.t.sol` | no address other than the owner can drain either vault, including through a `tx.origin` relay |
| 03 | `RoundingFuzz.t.sol` | for any seed deposit and donation, the attacker never profits and the victim's loss stays within a fixed bound |
| 04 | `testFuzz_replays_never_pay_twice` | a voucher pays out exactly once however many times it is replayed |

CI runs every lab on each push, with forge-std pinned.

## Run a lab

```bash
cd labs/01-reentrancy
forge install --no-git foundry-rs/forge-std
forge test -vvvv
```

(Install Foundry first: `curl -L https://foundry.paradigm.xyz | bash && foundryup`.)

## Docs

- [`docs/READING_LIST.md`](docs/READING_LIST.md): 3-week reading plan on smart contract security
- [`docs/Week 1-2 Study Digest and Bug Drills.pdf`](docs/Week%201-2%20Study%20Digest%20and%20Bug%20Drills.pdf): one-page summaries of each bug class plus 8 spot-the-bug drills

## What I learned

- State must be updated before external calls; locks are a second layer, not the fix.
- Every state-changing function needs an answer to "who is allowed to call this?"
- With integer math, the rounding direction and the empty-vault case are security decisions. A zero-share
  check alone does not stop a profitable inflation attack; the virtual offset does.
- In Foundry, `vm.prank` applies only to the very next external call, including calls nested in arguments.

## License

MIT
