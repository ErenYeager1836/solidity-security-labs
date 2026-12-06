# Reentrancy Lab

A tiny Foundry project that shows the classic reentrancy bug.

- `src/VulnerableBank.sol`  sends ETH before updating the balance (the bug)
- `src/Attacker.sol`        re-enters `withdraw()` from `receive()`
- `src/FixedBank.sol`       fix: update state first + reentrancy lock
- `test/Reentrancy.t.sol`   3 tests: exploit works, exploit fails on fixed bank, normal use still works

## Setup (Arch Linux)

    curl -L https://foundry.paradigm.xyz | bash
    foundryup
    cd reentrancy-lab
    git init
    forge install foundry-rs/forge-std
    forge test -vvv

(If `forge install` complains about git state, run `git add -A && git commit -m init` first.)

## What happens in the exploit

1. Bank holds 10 ETH from honest users. Attacker deposits 1 ETH (bank = 11 ETH).
2. Attacker calls `withdraw()`. The bank sends 1 ETH to the attacker contract
   BEFORE setting its balance to 0.
3. The attacker's `receive()` runs and calls `withdraw()` again. Its recorded balance
   is still 1 ETH, so the bank pays again. This repeats 11 times until the bank is empty.
4. Only then do the balance updates run, but the money is gone.

## Exercises

1. Run the tests with `-vvvv` and read the call trace to see the recursion.
2. Remove the `nonReentrant` modifier from FixedBank. Does the exploit still fail? Why?
3. Remove the checks-effects-interactions ordering but keep the lock. Does it still fail?
4. Change Attacker so it steals a different amount. What limits it?
5. Read about "read-only reentrancy" and cross-function reentrancy, then try to write a test.

For learning and your own testing only. Never run exploits against contracts you don't have permission to test.
