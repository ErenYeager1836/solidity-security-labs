# Smart contract security reading list (about 3 weeks, 30-60 min/day)

How to practice: for every report, STOP after reading the title and code snippet and
write down what you think the bug is. Then read the finding and compare.

## Week 1: Reentrancy and access control (you built these labs)
- Trail of Bits, Building Secure Smart Contracts (guidelines + "Not So Smart Contracts"): https://secure-contracts.com
- Ethernaut (levels: Fallback, Fallout, Telephone, Reentrance, Delegation): https://ethernaut.openzeppelin.com
- Damn Vulnerable DeFi (challenges: Unstoppable, Naive receiver, Truster)
- Solodit: search keywords "reentrancy" and "missing access control", filter severity High/Critical,
  read 10 findings. Note WHERE the missing check or ordering mistake was:
  https://solodit.cyfrin.io  (docs: https://docs.solodit.cyfrin.io)

## Week 2: Rounding and vault bugs (lab 3)
- OpenZeppelin, ERC-4626 guide (see the inflation attack section): https://docs.openzeppelin.com/contracts/erc4626
- OpenZeppelin, "A Novel Defense Against ERC4626 Inflation Attacks": https://www.openzeppelin.com/news/a-novel-defense-against-erc4626-inflation-attacks
- Cyfrin, Solodit checklist: donation attacks: https://www.cyfrin.io/blog/solodit-checklist-explained-3-donation-attacks
- A real critical finding: Zellic's Perennial report, "ERC-4626 inflation attack on Vault":
  https://reports.zellic.io/publications/perennial/findings/critical-vaultsol-erc-4626-inflation-attack-on-vault
- Beginner-friendly submissions on the same bug (CodeHawks First Flight, BriVault):
  https://codehawks.cyfrin.io/c/2025-11-brivault/s/266  and  https://codehawks.cyfrin.io/c/2025-11-brivault/s/296
- Solodit: search "inflation attack", "first depositor", "rounding", "donation"

## Week 3: Think like an auditor
- Trail of Bits, "246 Findings From our Smart Contract Audits": which bug types are most common in real audits:
  https://blog.trailofbits.com/2019/08/08/246-findings-from-our-smart-contract-audits-an-executive-summary/
- Pick one small CodeHawks First Flight or past CodeHawks or Sherlock contest (past Code4rena reports are still good reading), read the contest code for 2 hours WITHOUT reading the reports, write down suspected bugs, then compare with the real findings.
- Start a notes file: bug class, one-line "what to look for", example link.

## Habit
Keep a checklist of questions for every function:
1. Who is allowed to call this? Is it checked? (msg.sender, not tx.origin)
2. Does it send ETH or call an external contract? Is state updated BEFORE that call?
3. Is there division? Which way does it round, and can the result be zero?
4. Can someone change the numbers it depends on (donations, oracle, balances) just before the call?
