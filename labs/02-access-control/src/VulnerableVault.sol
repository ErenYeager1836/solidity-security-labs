// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice INTENTIONALLY VULNERABLE. For learning only.
/// Bug: setOwner() has no access check, so anyone can become the owner.
contract VulnerableVault {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function deposit() external payable {}

    function setOwner(address newOwner) external {
        owner = newOwner; // BUG: nobody checks who is calling
    }

    function withdrawAll() external {
        require(msg.sender == owner, "not owner");
        (bool ok, ) = owner.call{value: address(this).balance}("");
        require(ok, "transfer failed");
    }
}
