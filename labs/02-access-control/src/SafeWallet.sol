// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SafeWallet {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    function transferTo(address payable to, uint256 amount) external {
        require(msg.sender == owner, "not owner"); // direct caller, not tx.origin
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "transfer failed");
    }

    receive() external payable {}
}
