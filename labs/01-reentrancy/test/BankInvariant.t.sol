// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {FixedBank} from "../src/FixedBank.sol";

/// A depositor that tries to re-enter withdraw() every time it receives ETH.
contract Reenterer {
    FixedBank public immutable bank;
    uint256 public reentryAttempts;

    constructor(FixedBank _bank) {
        bank = _bank;
    }

    function deposit() external payable {
        bank.deposit{value: msg.value}();
    }

    function withdraw() external {
        bank.withdraw();
    }

    receive() external payable {
        ++reentryAttempts;
        // The fixed bank must refuse this; swallow the revert so the outer
        // withdraw still completes and the invariant sees the final state.
        try bank.withdraw() {} catch {}
    }
}

/// The fuzzer calls these in random order with random amounts and callers.
contract BankHandler is Test {
    FixedBank public immutable bank;
    Reenterer public immutable reenterer;
    address[] public users;
    uint256 public ghostDeposited;
    uint256 public ghostWithdrawn;

    constructor(FixedBank _bank) {
        bank = _bank;
        reenterer = new Reenterer(_bank);
        users.push(makeAddr("alice"));
        users.push(makeAddr("bob"));
        users.push(address(reenterer));
    }

    function deposit(uint256 who, uint256 amount) external {
        amount = bound(amount, 1, 1_000 ether);
        address user = users[who % users.length];
        vm.deal(address(this), amount);
        if (user == address(reenterer)) {
            reenterer.deposit{value: amount}();
        } else {
            vm.deal(user, amount);
            vm.prank(user);
            bank.deposit{value: amount}();
        }
        ghostDeposited += amount;
    }

    function withdraw(uint256 who) external {
        address user = users[who % users.length];
        uint256 owed = bank.balances(user);
        if (owed == 0) return;
        if (user == address(reenterer)) {
            reenterer.withdraw();
        } else {
            vm.prank(user);
            bank.withdraw();
        }
        ghostWithdrawn += owed;
    }

    function sumOfBalances() external view returns (uint256 total) {
        for (uint256 i = 0; i < users.length; ++i) {
            total += bank.balances(users[i]);
        }
    }
}

contract BankInvariantTest is Test {
    FixedBank bank;
    BankHandler handler;

    function setUp() public {
        bank = new FixedBank();
        handler = new BankHandler(bank);
        targetContract(address(handler));
    }

    /// The bank always holds exactly what it owes: no withdrawal, re-entrant or
    /// not, can take more than the caller's balance.
    function invariant_holdings_equal_sum_of_balances() public view {
        assertEq(address(bank).balance, handler.sumOfBalances());
    }

    /// Money in minus money out is what the bank holds.
    function invariant_conservation() public view {
        assertEq(handler.ghostDeposited() - handler.ghostWithdrawn(), address(bank).balance);
    }
}
