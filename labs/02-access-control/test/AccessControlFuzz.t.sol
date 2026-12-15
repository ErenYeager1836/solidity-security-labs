// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {FixedVault} from "../src/FixedVault.sol";
import {SafeWallet} from "../src/SafeWallet.sol";

/// Property tests: no caller other than the owner can take control or move funds,
/// whoever they are and whatever transaction origin they use.
contract AccessControlFuzzTest is Test {
    address owner = makeAddr("owner");

    function testFuzz_only_owner_can_change_owner(address caller, address newOwner) public {
        vm.assume(caller != owner);
        vm.prank(owner);
        FixedVault vault = new FixedVault();

        vm.prank(caller);
        vm.expectRevert("not owner");
        vault.setOwner(newOwner);
        assertEq(vault.owner(), owner);
    }

    function testFuzz_only_owner_can_withdraw(address caller, uint96 amount) public {
        vm.assume(caller != owner);
        vm.prank(owner);
        FixedVault vault = new FixedVault();
        vm.deal(address(vault), amount);

        vm.prank(caller);
        vm.expectRevert("not owner");
        vault.withdrawAll();
        assertEq(address(vault).balance, amount);
    }

    /// msg.sender, not tx.origin: even a call whose transaction the owner started
    /// is refused when it arrives through another contract.
    function testFuzz_wallet_ignores_tx_origin(address relay, address payable to, uint96 amount) public {
        vm.assume(relay != owner);
        vm.prank(owner);
        SafeWallet wallet = new SafeWallet();
        vm.deal(address(wallet), amount);

        vm.prank(relay, owner); // msg.sender = relay, tx.origin = owner
        vm.expectRevert("not owner");
        wallet.transferTo(to, amount);
        assertEq(address(wallet).balance, amount);
    }
}
