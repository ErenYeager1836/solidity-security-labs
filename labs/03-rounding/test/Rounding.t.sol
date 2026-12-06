// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockToken} from "../src/MockToken.sol";
import {VulnerableVault} from "../src/VulnerableVault.sol";
import {FixedVault} from "../src/FixedVault.sol";

contract RoundingTest is Test {
    MockToken token;
    address attacker = makeAddr("attacker");
    address victim = makeAddr("victim");

    function setUp() public {
        token = new MockToken();
        token.mint(attacker, 10 ether + 1);
        token.mint(victim, 10 ether);
    }

    /// First-depositor inflation attack.
    /// 1) attacker deposits 1 wei -> gets 1 share
    /// 2) attacker "donates" 10 tokens straight to the vault -> 1 share now worth ~10 tokens
    /// 3) victim deposits 10 tokens -> 10e18 * 1 / (10e18 + 1) rounds down to 0 shares
    /// 4) attacker redeems 1 share and takes everything
    function test_inflation_attack_steals_victim_deposit() public {
        VulnerableVault vault = new VulnerableVault(address(token));

        vm.startPrank(attacker);
        token.approve(address(vault), type(uint256).max);
        vault.deposit(1);
        token.transfer(address(vault), 10 ether); // donation, no shares minted
        vm.stopPrank();

        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        uint256 victimShares = vault.deposit(10 ether);
        vm.stopPrank();
        assertEq(victimShares, 0, "victim got 0 shares");

        // read the share balance BEFORE pranking: vm.prank only affects the very next call
        uint256 attackerShares = vault.shares(attacker);
        vm.prank(attacker);
        vault.withdraw(attackerShares);

        assertEq(token.balanceOf(attacker), 20 ether + 1, "attacker took both deposits");
        assertEq(token.balanceOf(victim), 0, "victim lost everything");
    }

    /// Same sequence against the fixed vault: the attacker loses money, the victim is fine.
    function test_fixed_vault_resists_inflation_attack() public {
        FixedVault vault = new FixedVault(address(token));

        vm.startPrank(attacker);
        token.approve(address(vault), type(uint256).max);
        vault.deposit(1);
        token.transfer(address(vault), 10 ether);
        vm.stopPrank();

        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        uint256 victimShares = vault.deposit(10 ether);
        vm.stopPrank();
        assertGt(victimShares, 0, "victim receives shares");

        // read the share balance BEFORE pranking: vm.prank only affects the very next call
        uint256 attackerShares = vault.shares(attacker);
        vm.prank(attacker);
        vault.withdraw(attackerShares);
        vm.prank(victim);
        vault.withdraw(victimShares);

        assertLt(token.balanceOf(attacker), 10 ether + 1, "attacker lost money");
        assertGe(token.balanceOf(victim), 9.9 ether, "victim keeps ~all funds");
    }

    /// Normal use of the fixed vault still works (tiny rounding loss only).
    function test_fixed_vault_roundtrip() public {
        FixedVault vault = new FixedVault(address(token));
        token.mint(victim, 90 ether); // victim now has 100 ether

        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        uint256 s = vault.deposit(100 ether);
        uint256 out = vault.withdraw(s);
        vm.stopPrank();

        assertApproxEqAbs(out, 100 ether, 1e3);
    }

    /// The zero-share check rejects dust deposits.
    function test_fixed_vault_rejects_zero_shares() public {
        FixedVault vault = new FixedVault(address(token));
        // make the share price huge so 1 wei of assets mints 0 shares
        token.mint(address(vault), 1e30);
        token.mint(victim, 1);
        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        vm.expectRevert("zero shares");
        vault.deposit(1);
        vm.stopPrank();
    }
}
