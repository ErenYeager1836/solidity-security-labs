// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VulnerableBank} from "../src/VulnerableBank.sol";
import {FixedBank} from "../src/FixedBank.sol";
import {Attacker} from "../src/Attacker.sol";

contract ReentrancyTest is Test {
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address hacker = makeAddr("hacker");

    function _fund(address bank) internal {
        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.prank(alice);
        VulnerableBank(bank).deposit{value: 5 ether}();
        vm.prank(bob);
        VulnerableBank(bank).deposit{value: 5 ether}();
    }

    /// The exploit: hacker puts in 1 ETH and walks away with everything (11 ETH).
    function test_exploit_drains_vulnerable_bank() public {
        VulnerableBank bank = new VulnerableBank();
        _fund(address(bank));
        assertEq(address(bank).balance, 10 ether);

        vm.deal(hacker, 1 ether);
        vm.startPrank(hacker);
        Attacker attacker = new Attacker(address(bank));
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(address(bank).balance, 0, "bank should be empty");
        assertEq(hacker.balance, 11 ether, "hacker should hold all funds");
    }

    /// The same exploit fails against the fixed bank.
    function test_exploit_fails_against_fixed_bank() public {
        FixedBank bank = new FixedBank();
        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.prank(alice);
        bank.deposit{value: 5 ether}();
        vm.prank(bob);
        bank.deposit{value: 5 ether}();

        vm.deal(hacker, 1 ether);
        vm.startPrank(hacker);
        Attacker attacker = new Attacker(address(bank));
        vm.expectRevert();
        attacker.attack{value: 1 ether}();
        vm.stopPrank();

        assertEq(address(bank).balance, 10 ether, "honest funds are safe");
    }

    /// Normal users can still deposit and withdraw on the fixed bank.
    function test_fixed_bank_normal_withdraw_works() public {
        FixedBank bank = new FixedBank();
        vm.deal(alice, 3 ether);
        vm.startPrank(alice);
        bank.deposit{value: 3 ether}();
        bank.withdraw();
        vm.stopPrank();

        assertEq(alice.balance, 3 ether);
        assertEq(bank.balances(alice), 0);
    }
}
