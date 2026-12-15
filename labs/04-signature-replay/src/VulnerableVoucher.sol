// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice INTENTIONALLY VULNERABLE. For learning only.
/// A treasury pays out ETH to anyone holding a voucher the signer signed off-chain.
/// Bugs:
///   1. The signed message has no nonce, so one voucher can be redeemed again and again.
///   2. It has no chain id or contract address, so a voucher for this treasury also
///      works on any copy of it (another deployment, a testnet, a fork).
///   3. ecrecover's result is not checked against address(0). If `signer` is ever unset,
///      any garbage signature passes.
contract VulnerableVoucher {
    address public signer;

    constructor(address _signer) payable {
        signer = _signer;
    }

    function redeem(address to, uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        bytes32 digest = keccak256(abi.encodePacked(to, amount));
        require(ecrecover(digest, v, r, s) == signer, "bad signature");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "transfer failed");
    }

    receive() external payable {}
}
