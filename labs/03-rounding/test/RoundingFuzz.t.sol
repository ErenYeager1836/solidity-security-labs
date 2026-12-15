// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockToken} from "../src/MockToken.sol";
import {FixedVault} from "../src/FixedVault.sol";

/// Property tests: the fixed vault must defeat the inflation attack for EVERY
/// attacker deposit, donation size and victim deposit, not only the numbers in
/// the walkthrough test.
contract RoundingFuzzTest is Test {
    MockToken token;
    FixedVault vault;
    address attacker = makeAddr("attacker");
    address victim = makeAddr("victim");

    function setUp() public {
        token = new MockToken();
        vault = new FixedVault(address(token));
    }

    function _attack(uint256 seed, uint256 donation, uint256 victimDeposit)
        internal
        returns (uint256 attackerStart, bool victimDeposited, uint256 victimShares)
    {
        attackerStart = seed + donation;
        token.mint(attacker, attackerStart);
        token.mint(victim, victimDeposit);

        vm.startPrank(attacker);
        token.approve(address(vault), type(uint256).max);
        vault.deposit(seed);
        token.transfer(address(vault), donation);
        vm.stopPrank();

        vm.startPrank(victim);
        token.approve(address(vault), type(uint256).max);
        try vault.deposit(victimDeposit) returns (uint256 s) {
            victimDeposited = true;
            victimShares = s;
        } catch {}
        vm.stopPrank();

        uint256 attackerShares = vault.shares(attacker);
        vm.prank(attacker);
        vault.withdraw(attackerShares);
    }

    /// The attacker never ends with more tokens than they started with.
    function testFuzz_inflation_attack_never_profits(uint256 seed, uint256 donation, uint256 victimDeposit)
        public
    {
        seed = bound(seed, 1, 1e24);
        donation = bound(donation, 0, 1e30);
        victimDeposit = bound(victimDeposit, 1, 1e30);

        (uint256 attackerStart,,) = _attack(seed, donation, victimDeposit);

        assertLe(token.balanceOf(attacker), attackerStart, "attacker profited");
    }

    /// Whatever the attacker does, the victim either keeps every token (the
    /// deposit reverted) or can redeem almost all of it. The loss bound comes
    /// from the 1e6 virtual shares: the victim can lose at most about a
    /// millionth of what the attacker burned on the donation, plus rounding.
    function testFuzz_victim_loss_is_bounded(uint256 seed, uint256 donation, uint256 victimDeposit) public {
        seed = bound(seed, 1, 1e24);
        donation = bound(donation, 0, 1e30);
        victimDeposit = bound(victimDeposit, 1, 1e30);

        (, bool deposited, uint256 victimShares) = _attack(seed, donation, victimDeposit);
        if (!deposited) {
            assertEq(token.balanceOf(victim), victimDeposit, "a reverted deposit costs nothing");
            return;
        }
        vm.prank(victim);
        uint256 out = vault.withdraw(victimShares);
        uint256 loss = victimDeposit - out;
        assertLe(loss, (seed + donation) / 1e6 + 2, "victim lost more than the virtual-share bound");
    }
}
