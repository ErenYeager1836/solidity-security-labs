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

Each lab has its own README with a step-by-step explanation of the attack and a set of exercises.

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
