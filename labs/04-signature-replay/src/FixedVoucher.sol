// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Fixed: EIP-712 typed data bound to this chain and this contract, a
/// per-recipient nonce that is consumed on use, a deadline, a zero-address check,
/// and rejection of malleable (high-s) signatures.
contract FixedVoucher {
    address public immutable signer;
    mapping(address => uint256) public nonces;

    bytes32 private constant VOUCHER_TYPEHASH =
        keccak256("Voucher(address to,uint256 amount,uint256 nonce,uint256 deadline)");
    bytes32 private constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    // secp256k1n / 2: signatures with s above this are the malleable twin of a valid one.
    uint256 private constant HALF_ORDER = 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    constructor(address _signer) payable {
        require(_signer != address(0), "zero signer");
        signer = _signer;
    }

    /// Recomputed on every call so a fork with a new chain id gets a new domain.
    function domainSeparator() public view returns (bytes32) {
        return keccak256(
            abi.encode(DOMAIN_TYPEHASH, keccak256("FixedVoucher"), keccak256("1"), block.chainid, address(this))
        );
    }

    function digest(address to, uint256 amount, uint256 nonce, uint256 deadline) public view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(VOUCHER_TYPEHASH, to, amount, nonce, deadline));
        return keccak256(abi.encodePacked("\x19\x01", domainSeparator(), structHash));
    }

    function redeem(address to, uint256 amount, uint256 deadline, uint8 v, bytes32 r, bytes32 s) external {
        require(block.timestamp <= deadline, "expired");
        require(uint256(s) <= HALF_ORDER, "malleable signature");
        uint256 nonce = nonces[to];
        address recovered = ecrecover(digest(to, amount, nonce, deadline), v, r, s);
        require(recovered != address(0) && recovered == signer, "bad signature");

        nonces[to] = nonce + 1; // effect before interaction
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "transfer failed");
    }

    receive() external payable {}
}
