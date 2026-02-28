//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";
import {AviToken} from "../src/AviToken.sol";
import {Airdrop} from "../src/Airdrop.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract DeployAirdrop is Script {
    AviToken public token;
    Airdrop public airdrop;
    bytes32 private MERKLE_ROOT = 0x6927a00fcc3140471cea95147e759492862ac40f2e9adc575176e0f6ae460f24;

    function run() external returns (Airdrop, AviToken) {
        bytes32 merkleRoot = bytes32(vm.envUint("MERKLE_ROOT"));
        vm.startBroadcast();
        token = new AviToken();
        airdrop = new Airdrop(IERC20(address(token)), merkleRoot);
        token.mint(token.owner(), 1000e18);
        IERC20(token).transfer(address(airdrop), 1000e18);
        vm.stopBroadcast();
        return (airdrop, token);
    }
}
