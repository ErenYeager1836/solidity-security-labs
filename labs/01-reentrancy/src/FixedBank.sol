// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Fixed version: checks-effects-interactions + a reentrancy lock.
contract FixedBank {
    mapping(address => uint256) public balances;
    bool private locked;

    modifier nonReentrant() {
        require(!locked, "reentrant");
        locked = true;
        _;
        locked = false;
    }

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external nonReentrant {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "no balance");

        // EFFECT first
        balances[msg.sender] = 0;

        // INTERACTION last
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");
    }

    function totalHoldings() external view returns (uint256) {
        return address(this).balance;
    }
}
