//SPDX-License-Identifer: MIT

pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {Merkle} from "murky/src/Merkle.sol";
// import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {AviToken} from "../src/AviToken.sol";
import {Airdrop} from "../src/Airdrop.sol";
import {DeployAirdrop} from "../script/DeployAirdrop.s.sol";
import {ZkSyncChainChecker} from "foundry-devops/src/ZkSyncChainChecker.sol";

contract AirdropTest is Test, ZkSyncChainChecker {
    Airdrop public airdrop;
    AviToken public token;
    Merkle public merkle;
    DeployAirdrop deployer;
    bytes32 public expectedMerkleRoot;
    bytes32 public actualMerkleRoot;
    address public user1;
    address public user2;
    address public user3;
    address public gasPayer;
    bytes32[] public data;
    uint256 privateKey;
    uint8 public v;
    bytes32 public r;
    bytes32 public s;
    bytes32 public messageDigest;

    uint256 public CLAIM_AMOUNT = 25e18;

    function setUp() public {
        (user1, privateKey) = makeAddrAndKey("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");
        gasPayer = makeAddr("gasPayer");
        data = new bytes32[](3);
        merkle = new Merkle();

        data[0] = keccak256(bytes.concat(keccak256(abi.encode(user1, CLAIM_AMOUNT))));
        data[1] = keccak256(bytes.concat(keccak256(abi.encode(user2, CLAIM_AMOUNT))));
        data[2] = keccak256(bytes.concat(keccak256(abi.encode(user3, CLAIM_AMOUNT))));
        actualMerkleRoot = merkle.getRoot(data);

        if (!isZkSyncChain()) {
            deployer = new DeployAirdrop();
            (airdrop, token) = deployer.run();
        } else {
            // token = new ERC20Mock();
            token = new AviToken();

            airdrop = new Airdrop(token, actualMerkleRoot);
            token.mint(token.owner(), 1000e18);
            token.transfer(address(airdrop), 1000e18);
        }
    }

    function testClaimSuccess() public {
        console.log("merkle root is ");
        // console.logBytes32(actualMerkleRoot);
        // console.log("user1 address ", user1);
        console.logBytes32(actualMerkleRoot);
        // console.log("user1 private key ", privateKey);
        uint256 initialBalance = token.balanceOf(user1);
        bytes32[] memory proof = merkle.getProof(data, 0);
        console.log("proof contents");
        console.logBytes32(proof[0]);
        console.logBytes32(proof[1]);
        //user 1 signs message
        messageDigest = airdrop.getMessageDigest(user1, CLAIM_AMOUNT);
        (v, r, s) = vm.sign(privateKey, messageDigest);
        //user gas payer calls claim for user1
        vm.startPrank(gasPayer);
        vm.expectEmit(true, false, false, true);
        emit Airdrop.Claim(user1, CLAIM_AMOUNT);
        airdrop.claim(user1, CLAIM_AMOUNT, proof, v, r, s);
        vm.stopPrank();
        assertEq(token.balanceOf(user1), initialBalance + CLAIM_AMOUNT);
    }

    function testClaimInvalidProof() public {
        bytes32[] memory invalidProof = new bytes32[](1);
        invalidProof[0] = keccak256("invalid proof");
        messageDigest = airdrop.getMessageDigest(user1, CLAIM_AMOUNT);
        (v, r, s) = vm.sign(privateKey, messageDigest);
        vm.startPrank(gasPayer);
        vm.expectRevert(Airdrop.Airdrop__InvalidProof.selector);
        airdrop.claim(user1, CLAIM_AMOUNT, invalidProof, v, r, s);
        vm.stopPrank();
    }

    function testDoubleClaim() public {
        bytes32[] memory proof = merkle.getProof(data, 0);
        messageDigest = airdrop.getMessageDigest(user1, CLAIM_AMOUNT);
        (v, r, s) = vm.sign(privateKey, messageDigest);
        vm.startPrank(gasPayer);
        airdrop.claim(user1, CLAIM_AMOUNT, proof, v, r, s);
        vm.expectRevert(Airdrop.Airdrop__AddressHasAlreadyClaimed.selector);
        airdrop.claim(user1, CLAIM_AMOUNT, proof, v, r, s);
        vm.stopPrank();
    }

    function testClaimWrongAmount() public {
        bytes32[] memory proof = merkle.getProof(data, 0);
        messageDigest = airdrop.getMessageDigest(user1, 20e18);
        (v, r, s) = vm.sign(privateKey, messageDigest);
        vm.startPrank(gasPayer);
        vm.expectRevert(Airdrop.Airdrop__InvalidProof.selector);
        airdrop.claim(user1, 20e18, proof, v, r, s);
        vm.stopPrank();
    }

    function testGetAirdropToken() public view {
        assertEq(address(token), address(airdrop.getAirdropToken()));
    }

    function testGetMerkleRoot() public view {
        assertEq(actualMerkleRoot, airdrop.getMerkleRoot());
    }
}
