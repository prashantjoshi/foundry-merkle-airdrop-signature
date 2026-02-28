//SPDX-License-Identifer: MIT

pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {Airdrop} from "../src/Airdrop.sol";
import {DevOpsTools} from "foundry-devops/src/DevOpsTools.sol";

/**
 * @title Claim Airdrop script
 * @author Prashant Joshi
 * @notice deploy Airdrop and AviToken using DeployAirdrop.s.sol first, copy the necessary addresses, proofs
 */
contract ClaimAirdrop is Script {
    error ClaimAirdropScript__InvalidSingatureLength();

    address public CLAIM_ADDRESS = 0x29E3b139f4393aDda86303fcdAa35F60Bb7092bF;
    uint256 public CLAIM_AMOUNT = 25e18;
    bytes32 ROOT = 0x6927a00fcc3140471cea95147e759492862ac40f2e9adc575176e0f6ae460f24;
    bytes32 PROOF1 = 0x8ebcc963f0588d1ded1ebd0d349946755f27e95d1917f9427a207d8935e04d4b;
    bytes32 PROOF2 = 0x8d43912f8c6ae956e3de285a360612a3f55485c92fe96ec5963b90ec427e4707;
    uint256 privateKey = 73166407091042155716902825851505357749736495797346285173092161763361892945640; //private key of user1
    bytes32 hexPrivateKey = 0xa1c2b8080ed4b6f56211e0295659ef87dd454b0a884198c10384f230525d4ee8;
    bytes private signature =
        hex"f2816772048d4a709f0b1096e9b62389627c47f4e5117d56bc3b475069879dec2d7f698db6cef12453c8299d99df71f370ea59e6c2b260cd07c7df106faebf571b";
    // address merkleAirdropAddress = 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512;
    // bytes32 messageDigest = 0x05ce9fd72300e128ab5a30ad4d7812762975a3c5617c4d4e4dd99613bf3c41b9;
    bytes32[] public PROOF;

    function splitSignature(bytes memory sig) private pure returns (uint8 v, bytes32 r, bytes32 s) {
        if (sig.length != 65) {
            revert ClaimAirdropScript__InvalidSingatureLength();
        }
        assembly {
            // Load the first 32 bytes (r)
            r := mload(add(sig, 0x20)) // 0x20 is 32 in hexadecimal
            // Load the next 32 bytes (s)
            s := mload(add(sig, 0x40)) // 0x40 is 64 in hexadecimal
            // Load the last byte (v)
            // v is the first byte of the 32-byte word starting at offset 96 (0x60)
            v := byte(0, mload(add(sig, 0x60))) // 0x60 is 96 in hexadecimal
        }
        return (v, r, s);
    }

    function claimAirdrop(address airdopAddress) public {
        PROOF = [PROOF1, PROOF2];
        (uint8 v, bytes32 r, bytes32 s) = splitSignature(signature);
        Airdrop(airdopAddress).claim(CLAIM_ADDRESS, CLAIM_AMOUNT, PROOF, v, r, s);
    }

    function run() external {
        vm.startBroadcast();
        address airdopContractAddress = DevOpsTools.get_most_recent_deployment("Airdrop", block.chainid);
        console.log("airdrop deployment address ", airdopContractAddress);
        claimAirdrop(airdopContractAddress);
        vm.stopBroadcast();
    }
}
