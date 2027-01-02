// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {DeNSUniversalResolver, INameNFT} from "../src/DeNSUniversalResolver.sol";

/// @notice Deploys the DeNS universal resolver, the router contract that lets viem-based apps
///         and wallets resolve `.avax` names via `universalResolverAddress`.
/// @dev    NameNFT lives at the same address on Avalanche mainnet and Fuji, so one script
///         serves both. Deploying with CREATE2 (`DEPLOY_SALT`) keeps the resolver's address
///         identical across chains regardless of deployer nonce.
///
/// Usage (Fuji first, then mainnet):
///   forge script script/DeployDeNSUniversalResolver.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
///   forge script script/DeployDeNSUniversalResolver.s.sol --rpc-url main --broadcast --private-key $DEPLOYER_PK [--verify]
contract DeployDeNSUniversalResolver is Script {
    bytes32 public constant DEPLOY_SALT = keccak256("growecosystems");
    // Decent Name Service (same address on all blockchains).
    // address constant NAME_NFT = 0x9D51D507BC7264d4fE8Ad1cf7Fe191933A0a81d6;
    address constant NAME_NFT = 0xB671973E737c1793eE5AbCaA97769d7a81445704;

    function run() external returns (DeNSUniversalResolver resolver) {
        vm.startBroadcast();
        resolver = new DeNSUniversalResolver{salt: DEPLOY_SALT}(INameNFT(NAME_NFT));
        vm.stopBroadcast();

        console.log("DeNSUniversalResolver:", address(resolver));
        console.log("answers from NameNFT:", address(resolver.dens()));
    }
}
