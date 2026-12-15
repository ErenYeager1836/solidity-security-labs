// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VulnerableVoucher} from "../src/VulnerableVoucher.sol";
import {FixedVoucher} from "../src/FixedVoucher.sol";

contract SignatureReplayTest is Test {
    uint256 signerKey = 0xA11CE;
    address signer;
    address payable alice = payable(makeAddr("alice"));
    uint256 constant N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;

    function setUp() public {
        signer = vm.addr(signerKey);
    }

    // ---------- Vulnerable ----------

    function test_one_voucher_is_redeemed_until_the_treasury_is_empty() public {
        VulnerableVoucher treasury = new VulnerableVoucher{value: 10 ether}(signer);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, keccak256(abi.encodePacked(alice, uint256(1 ether))));

        for (uint256 i = 0; i < 10; ++i) {
            treasury.redeem(alice, 1 ether, v, r, s); // same signature, ten times
        }
        assertEq(alice.balance, 10 ether, "1 ETH voucher paid out 10 ETH");
        assertEq(address(treasury).balance, 0);
    }

    function test_voucher_replays_on_a_second_deployment() public {
        VulnerableVoucher a = new VulnerableVoucher{value: 1 ether}(signer);
        VulnerableVoucher b = new VulnerableVoucher{value: 1 ether}(signer);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(signerKey, keccak256(abi.encodePacked(alice, uint256(1 ether))));

        a.redeem(alice, 1 ether, v, r, s);
        b.redeem(alice, 1 ether, v, r, s); // signed for "the treasury", not for b
        assertEq(alice.balance, 2 ether);
    }

    function test_unset_signer_accepts_garbage() public {
        VulnerableVoucher treasury = new VulnerableVoucher{value: 1 ether}(address(0));
        // v = 0 is invalid, so ecrecover returns address(0), which equals signer.
        treasury.redeem(alice, 1 ether, 0, bytes32(uint256(1)), bytes32(uint256(1)));
        assertEq(alice.balance, 1 ether);
    }

    // ---------- Fixed ----------

    function _sign(FixedVoucher t, uint256 amount, uint256 nonce, uint256 deadline)
        internal
        view
        returns (uint8 v, bytes32 r, bytes32 s)
    {
        return vm.sign(signerKey, t.digest(alice, amount, nonce, deadline));
    }

    function test_fixed_voucher_pays_once() public {
        FixedVoucher t = new FixedVoucher{value: 10 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _sign(t, 1 ether, 0, deadline);

        t.redeem(alice, 1 ether, deadline, v, r, s);
        vm.expectRevert("bad signature"); // nonce is now 1, the signature was for 0
        t.redeem(alice, 1 ether, deadline, v, r, s);
        assertEq(alice.balance, 1 ether);
    }

    function test_fixed_voucher_is_bound_to_one_contract_and_chain() public {
        FixedVoucher a = new FixedVoucher{value: 1 ether}(signer);
        FixedVoucher b = new FixedVoucher{value: 1 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _sign(a, 1 ether, 0, deadline);

        vm.expectRevert("bad signature");
        b.redeem(alice, 1 ether, deadline, v, r, s);

        vm.chainId(block.chainid + 1); // same contract, after a chain fork
        vm.expectRevert("bad signature");
        a.redeem(alice, 1 ether, deadline, v, r, s);
    }

    function test_fixed_voucher_rejects_the_malleable_twin() public {
        FixedVoucher t = new FixedVoucher{value: 2 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _sign(t, 1 ether, 0, deadline);
        // (r, n - s, v ^ 1) recovers the same address: a second valid-looking signature.
        bytes32 s2 = bytes32(N - uint256(s));
        uint8 v2 = v == 27 ? 28 : 27;
        assertEq(ecrecover(t.digest(alice, 1 ether, 0, deadline), v2, r, s2), signer);

        vm.expectRevert("malleable signature");
        t.redeem(alice, 1 ether, deadline, v2, r, s2);
    }

    function test_fixed_voucher_expires() public {
        FixedVoucher t = new FixedVoucher{value: 1 ether}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _sign(t, 1 ether, 0, deadline);
        vm.warp(deadline + 1);
        vm.expectRevert("expired");
        t.redeem(alice, 1 ether, deadline, v, r, s);
    }

    function test_fixed_voucher_refuses_zero_signer() public {
        vm.expectRevert("zero signer");
        new FixedVoucher(address(0));
    }

    /// Whatever amount and however many attempts, total paid never exceeds what
    /// distinct signed vouchers allow.
    function testFuzz_replays_never_pay_twice(uint96 amount, uint8 attempts) public {
        amount = uint96(bound(amount, 1, 1e24));
        attempts = uint8(bound(attempts, 1, 20));
        FixedVoucher t = new FixedVoucher{value: uint256(amount) * 20}(signer);
        uint256 deadline = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _sign(t, amount, 0, deadline);
        t.redeem(alice, amount, deadline, v, r, s);
        for (uint256 i = 1; i < attempts; ++i) {
            try t.redeem(alice, amount, deadline, v, r, s) {} catch {}
        }
        assertEq(alice.balance, amount);
    }
}
