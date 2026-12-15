# Signature Replay Lab

A treasury pays out ETH to anyone holding a voucher that an off-chain signer signed.
The vulnerable version trusts a bare `ecrecover` over `(to, amount)`.

- `src/VulnerableVoucher.sol`  no nonce, no chain id or contract in the message, `ecrecover` never checked against `address(0)`
- `src/FixedVoucher.sol`       EIP-712 domain (name, version, `block.chainid`, `address(this)`), per-recipient nonce, deadline, low-s check, zero-address check
- `test/SignatureReplay.t.sol` 9 tests: three exploits, five properties of the fix, one fuzz test

## Run

    forge install --no-git foundry-rs/forge-std
    forge test -vvvv

## The attacks (all in the test)
1. **Replay.** The signer signs one voucher for 1 ETH. The holder calls `redeem` with the same signature
   until the treasury is empty, because nothing in the contract remembers that the voucher was used.
2. **Cross-deployment replay.** The digest is `keccak256(to, amount)`. A second treasury with the same signer
   (a redeploy, a testnet copy, a chain fork) accepts the exact same signature.
3. **Unset signer.** `ecrecover` returns `address(0)` for an invalid signature instead of reverting.
   If `signer` was never set, `address(0) == signer` and any garbage `(v, r, s)` pays out.

## Why the fix works
- The nonce is part of the signed data and is bumped *before* the ETH transfer, so each signature is good once.
- The EIP-712 domain includes `block.chainid` and `address(this)` and is recomputed on every call, so a
  signature for one contract on one chain is worthless anywhere else, including after a fork changes the chain id.
- For every valid `(r, s)` there is a twin `(r, n - s)` that recovers the same address. Here the nonce already
  stops the twin from being spent twice, but any code that uses the signature itself as an id (a mapping of
  "used signatures") would be bypassed. Rejecting `s > n/2` closes that, as OpenZeppelin's `ECDSA` does.
- The deadline limits how long a leaked voucher is useful.

## Exercises
1. Remove the nonce from `FixedVoucher.digest`. Which test fails first, and what does the trace show?
2. Replace the nonce with a `mapping(bytes32 => bool) usedSignatures` keyed on `keccak256(v, r, s)` and drop the
   low-s check. Write a test that redeems twice using the malleable twin.
3. Cache the domain separator in the constructor instead. Use `vm.chainId` to show the cached version accepts a
   signature after a fork changes the chain id. How does OpenZeppelin's `EIP712` handle this?
4. Swap the hand-written recovery for OpenZeppelin's `ECDSA.recover` and `EIP712`. Which checks can you delete?

For learning and your own testing only.
