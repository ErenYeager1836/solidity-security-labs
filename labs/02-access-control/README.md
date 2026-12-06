# Access Control Lab

Two classic access control bugs, each with an exploit, a fix and tests.

| Bug | Vulnerable | Fixed | Exploit |
|---|---|---|---|
| Missing access check on `setOwner` | `VulnerableVault` | `FixedVault` | call `setOwner(me)` then `withdrawAll()` |
| `tx.origin` used for auth | `TxOriginWallet` | `SafeWallet` | `PhishingAttacker` (owner sends it ETH) |

## Run

    git init
    forge install foundry-rs/forge-std
    forge test -vvvv

## Key ideas
- `msg.sender` = whoever called THIS function (the direct caller).
- `tx.origin` = the human wallet that started the whole transaction. Never use it for authorization.
- Every state-changing function should answer: "who is allowed to call this?"

## Exercises
1. In `FixedVault`, remove `onlyOwner` from `withdrawAll()` only (keep it on `setOwner`). Can the hacker steal funds? Who receives the ETH? Is it still a bug worth reporting?
2. Make `FixedVault.setOwner` a 2-step transfer: `proposeOwner` then `acceptOwnership`. What bug does that prevent? (Hint: typo in the new address.)
3. Write a test where the owner calls the wallet from a contract that forwards calls. Why does `tx.origin` auth break legit use too?
4. Look for the same bug in the wild: search Solodit for "missing access control" and read 3 reports. Note where the missing check was (initializer, setter, mint, upgrade).

For learning and your own testing only.
