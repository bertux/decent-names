// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {console} from "forge-std/Script.sol";
import {Create3Factory} from "../src/Create3Factory.sol";
import {DeNSUniversalResolver, INameNFT} from "../src/DeNSUniversalResolver.sol";
import {Create3Deployer} from "./Create3Deployer.sol";

/// @notice Deploys the DeNS universal resolver, the router contract that lets viem-based apps
///         and wallets resolve `.avax` names via `universalResolverAddress`.
/// @dev    Deployed via Create3Factory (itself deployed via Safe Singleton Factory CREATE2),
///         keeping the resolver's address identical across chains regardless of nonce or constructor args.
///
/// Usage (Fuji first, then mainnet):
///   forge script script/DeployDeNSUniversalResolver.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
///   forge script script/DeployDeNSUniversalResolver.s.sol --rpc-url main --broadcast --private-key $DEPLOYER_PK [--verify]
contract DeployDeNSUniversalResolver is Create3Deployer {
    // Decent Name Service (same address on all blockchains).
    // address constant NAME_NFT = 0x9D51D507BC7264d4fE8Ad1cf7Fe191933A0a81d6;
    address constant NAME_NFT = 0xB671973E737c1793eE5AbCaA97769d7a81445704;

    function run() external returns (DeNSUniversalResolver resolver) {
        vm.startBroadcast();
        Create3Factory factory = _ensureFactory();
        resolver = DeNSUniversalResolver(
            _deployCreate3(
                factory,
                "DeNSUniversalResolver",
                abi.encodePacked(
                    type(DeNSUniversalResolver).creationCode, abi.encode(INameNFT(NAME_NFT))
                )
            )
        );
        vm.stopBroadcast();

        console.log("Create3Factory:", address(factory));
        console.log("DeNSUniversalResolver:", address(resolver));
        console.log("answers from NameNFT:", address(resolver.dens()));
    }
}
