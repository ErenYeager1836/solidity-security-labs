// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice INTENTIONALLY VULNERABLE. For learning only.
/// Bug: withdraw() sends ETH *before* zeroing the user's balance.
contract VulnerableBank {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external {
        uint256 amount = balances[msg.sender];
        require(amount > 0, "no balance");

        // INTERACTION happens first: the receiver's code runs here
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "transfer failed");

        // EFFECT happens too late: balance is still non-zero during the call above
        balances[msg.sender] = 0;
    }

    function totalHoldings() external view returns (uint256) {
        return address(this).balance;
    }
}
