// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {NameNFT} from "../src/NameNFT.sol";
import {SubdomainRegistrar, INameNFT} from "../src/SubdomainRegistrar.sol";

/// @notice Deploys the Decent Name Service.
/// @dev NameNFT takes the TLD label (e.g. "avax", configurable via DENS_TLD); the registrar takes the NameNFT address.
///
/// Usage (Fuji):
///   forge script script/Deploy.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
///   DENS_TLD=eth forge script script/Deploy.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
contract Deploy is Script {
    bytes32 public constant DEPLOY_SALT = keccak256("growecosystems");

    function run() external returns (NameNFT nft, SubdomainRegistrar registrar) {
        string memory tld = vm.envOr("DENS_TLD", string("avax"));

        vm.startBroadcast();
        nft = new NameNFT{salt: DEPLOY_SALT}(tld);
        registrar = new SubdomainRegistrar{salt: DEPLOY_SALT}(INameNFT(address(nft)));
        vm.stopBroadcast();

        console.log("NameNFT            :", address(nft));
        console.log("SubdomainRegistrar :", address(registrar));
        console.log("name()             :", nft.name());
        console.log("tld()              :", nft.tld());
        console.log("getFee(6) (wei)    :", nft.getFee(6));
    }
}
