// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VulnerableVault} from "../src/VulnerableVault.sol";
import {FixedVault} from "../src/FixedVault.sol";
import {TxOriginWallet} from "../src/TxOriginWallet.sol";
import {SafeWallet} from "../src/SafeWallet.sol";
import {PhishingAttacker} from "../src/PhishingAttacker.sol";

contract AccessControlTest is Test {
    address owner = makeAddr("owner");
    address alice = makeAddr("alice");
    address hacker = makeAddr("hacker");

    // ---------- Bug 1: missing access control ----------

    function test_anyone_can_steal_vault() public {
        vm.prank(owner);
        VulnerableVault vault = new VulnerableVault();
        vm.deal(alice, 10 ether);
        vm.prank(alice);
        vault.deposit{value: 10 ether}();

        vm.startPrank(hacker);
        vault.setOwner(hacker); // no check!
        vault.withdrawAll();
        vm.stopPrank();

        assertEq(hacker.balance, 10 ether);
        assertEq(address(vault).balance, 0);
    }

    function test_fixed_vault_blocks_takeover() public {
        vm.prank(owner);
        FixedVault vault = new FixedVault();
        vm.deal(alice, 10 ether);
        vm.prank(alice);
        vault.deposit{value: 10 ether}();

        vm.prank(hacker);
        vm.expectRevert("not owner");
        vault.setOwner(hacker);

        assertEq(vault.owner(), owner);
        assertEq(address(vault).balance, 10 ether);
    }

    function test_fixed_vault_owner_can_still_withdraw() public {
        vm.prank(owner);
        FixedVault vault = new FixedVault();
        vm.deal(alice, 3 ether);
        vm.prank(alice);
        vault.deposit{value: 3 ether}();

        vm.prank(owner);
        vault.withdrawAll();
        assertEq(owner.balance, 3 ether);
    }

    // ---------- Bug 2: tx.origin phishing ----------

    function test_tx_origin_phishing_drains_wallet() public {
        vm.deal(owner, 11 ether);
        vm.prank(owner);
        TxOriginWallet wallet = new TxOriginWallet{value: 10 ether}();

        vm.prank(hacker);
        PhishingAttacker phish = new PhishingAttacker(address(wallet));

        // The owner is tricked into sending 1 ETH to the "airdrop" contract.
        // prank(sender, origin): msg.sender = owner, tx.origin = owner
        vm.prank(owner, owner);
        (bool ok, ) = address(phish).call{value: 1 ether}("");

        assertTrue(ok);
        assertEq(address(wallet).balance, 0, "wallet drained");
        assertEq(hacker.balance, 10 ether, "hacker got the wallet funds");
    }

    function test_msg_sender_wallet_resists_phishing() public {
        vm.deal(owner, 11 ether);
        vm.prank(owner);
        SafeWallet wallet = new SafeWallet{value: 10 ether}();

        vm.prank(hacker);
        PhishingAttacker phish = new PhishingAttacker(address(wallet));

        vm.prank(owner, owner);
        (bool ok, ) = address(phish).call{value: 1 ether}("");

        assertFalse(ok, "phishing call reverted");
        assertEq(address(wallet).balance, 10 ether, "funds safe");
        assertEq(hacker.balance, 0);
    }
}
