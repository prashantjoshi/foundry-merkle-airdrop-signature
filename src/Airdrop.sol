//SPDX-License-Identifer: MIT

pragma solidity ^0.8.30;

import {IERC20, SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/**
 * @title Airdrop contract using merkle tree and signatures
 * @author Prashant Joshi
 * @notice This contract allows users to claim tokens by themselves or on behalf of other users provided they have authorized them by signing the message
 * merkle leaf = address + amount
 */
contract Airdrop is EIP712 {
    using SafeERC20 for IERC20;

    IERC20 private immutable i_aviToken;
    bytes32 private immutable i_merkleRoot;
    mapping(address user => bool claimed) private s_hasClaimed;

    struct AirdropClaim {
        address account;
        uint256 amount;
    }

    bytes32 private MESSAGE_TYPEHASH = keccak256("AirdropClaim(address account,uint256 amount)");

    event Claim(address indexed account, uint256 amount);

    error Airdrop__InvalidProof();
    error Airdrop__AddressHasAlreadyClaimed();
    error Airdrop__InvalidSignature();

    constructor(IERC20 _aviToken, bytes32 _merkleRoot) EIP712("PrashAirdrop", "1") {
        i_aviToken = _aviToken;
        i_merkleRoot = _merkleRoot;
    }

    function claim(address account, uint256 amount, bytes32[] calldata merkleProof, uint8 v, bytes32 r, bytes32 s)
        external
    {
        //Checks
        if (s_hasClaimed[account]) {
            revert Airdrop__AddressHasAlreadyClaimed();
        }
        if (!_isValidSignature(account, getMessageDigest(account, amount), v, r, s)) {
            revert Airdrop__InvalidSignature();
        }
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(account, amount))));

        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert Airdrop__InvalidProof();
        }
        //Effects
        s_hasClaimed[account] = true;

        //Interactions
        emit Claim(account, amount);
        i_aviToken.safeTransfer(account, amount);
    }

    function _isValidSignature(address expectedSigner, bytes32 digest, uint8 v, bytes32 r, bytes32 s)
        internal
        pure
        returns (bool)
    {
        (address actualSigner,,) = ECDSA.tryRecover(digest, v, r, s);
        return (actualSigner != address(0) && actualSigner == expectedSigner);
    }

    function getMessageDigest(address _account, uint256 _amount) public view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(MESSAGE_TYPEHASH, AirdropClaim({account: _account, amount: _amount})));
        return _hashTypedDataV4(structHash);
    }

    function getMerkleRoot() public view returns (bytes32) {
        return i_merkleRoot;
    }

    function getAirdropToken() public view returns (IERC20) {
        return i_aviToken;
    }
}
