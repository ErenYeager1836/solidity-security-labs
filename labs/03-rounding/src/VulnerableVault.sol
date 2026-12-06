// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MockToken} from "./MockToken.sol";

/// @notice INTENTIONALLY VULNERABLE. For learning only.
/// A share-based vault: depositors get shares worth a fraction of the vault's tokens.
/// Bug: shares are rounded DOWN and nothing stops the result being 0, and the
/// share price can be inflated by sending tokens straight to the vault ("donation").
contract VulnerableVault {
    MockToken public immutable asset;
    mapping(address => uint256) public shares;
    uint256 public totalShares;

    constructor(address _asset) {
        asset = MockToken(_asset);
    }

    function totalAssets() public view returns (uint256) {
        return asset.balanceOf(address(this)); // includes raw donations
    }

    function deposit(uint256 assets) external returns (uint256 minted) {
        minted = totalShares == 0 ? assets : (assets * totalShares) / totalAssets(); // BUG: can round to 0
        asset.transferFrom(msg.sender, address(this), assets);
        shares[msg.sender] += minted;
        totalShares += minted;
    }

    function withdraw(uint256 shareAmount) external returns (uint256 assets) {
        assets = (shareAmount * totalAssets()) / totalShares;
        shares[msg.sender] -= shareAmount;
        totalShares -= shareAmount;
        asset.transfer(msg.sender, assets);
    }
}
