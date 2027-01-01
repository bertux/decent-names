// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {console} from "forge-std/Script.sol";
import {Create3Factory} from "../src/Create3Factory.sol";
import {NameNFT} from "../src/NameNFT.sol";
import {SubdomainRegistrar, INameNFT} from "../src/SubdomainRegistrar.sol";
import {Create3Deployer} from "./Create3Deployer.sol";

/// @notice Deploys the Decent Name Service via Create3Factory (deployed via Safe Singleton Factory).
/// @dev NameNFT takes the TLD label (e.g. "avax", configurable via DENS_TLD); the registrar takes the NameNFT address.
///
/// Usage (Fuji):
///   forge script script/Deploy.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
///   DENS_TLD=eth forge script script/Deploy.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
contract Deploy is Create3Deployer {
    function run() external returns (NameNFT nft, SubdomainRegistrar registrar) {
        string memory tld = vm.envOr("DENS_TLD", string("avax"));

        vm.startBroadcast();
        Create3Factory factory = _ensureFactory();
        nft = NameNFT(
            _deployCreate3(
                factory, "NameNFT", abi.encodePacked(type(NameNFT).creationCode, abi.encode(tld))
            )
        );
        registrar = SubdomainRegistrar(
            _deployCreate3(
                factory,
                "SubdomainRegistrar",
                abi.encodePacked(
                    type(SubdomainRegistrar).creationCode, abi.encode(INameNFT(address(nft)))
                )
            )
        );
        vm.stopBroadcast();

        console.log("Create3Factory     :", address(factory));
        console.log("NameNFT            :", address(nft));
        console.log("SubdomainRegistrar :", address(registrar));
        console.log("name()             :", nft.name());
        console.log("tld()              :", nft.tld());
        console.log("getFee(6) (wei)    :", nft.getFee(6));
    }
}
