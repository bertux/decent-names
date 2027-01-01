// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {console} from "forge-std/Script.sol";
import {Create3Factory} from "../src/Create3Factory.sol";
import {NameNFT} from "../src/NameNFT.sol";
import {SubdomainRegistrar, INameNFT} from "../src/SubdomainRegistrar.sol";
import {Create3Deployer} from "./Create3Deployer.sol";

/// @notice Deploys the Decent Name Service via Create3Factory (deployed via Safe Singleton Factory).
/// @dev NameNFT takes the TLD label (DENS_TLD, default "avax"), annual length-based fees
///      (DENS_FEE_LEN1..4, DENS_DEFAULT_FEE), and optional Superfluid config (DENS_SUPER_TOKEN,
///      DENS_CFA_FORWARDER — when DENS_SUPER_TOKEN is set, CFAv1Forwarder defaults to the
///      multichain address 0xcfA132E353cB4E398080B9700609bb008eceB125).
///
/// Usage (Fuji):
///   forge script script/Deploy.s.sol --rpc-url fuji --broadcast --private-key $DEPLOYER_PK [--verify]
///   DENS_SUPER_TOKEN=0x... forge script script/Deploy.s.sol --rpc-url main --broadcast --private-key $DEPLOYER_PK [--verify]
contract Deploy is Create3Deployer {
    /// @dev Superfluid CFAv1Forwarder deterministic address across all supported EVM chains.
    address internal constant SUPERFLUID_CFA_FORWARDER = 0xcfA132E353cB4E398080B9700609bb008eceB125;

    function run() external returns (NameNFT nft, SubdomainRegistrar registrar) {
        string memory tld = vm.envOr("DENS_TLD", string("avax"));
        uint256 feeLen1 = vm.envOr("DENS_FEE_LEN1", uint256(0.5 ether));
        uint256 feeLen2 = vm.envOr("DENS_FEE_LEN2", uint256(0.1 ether));
        uint256 feeLen3 = vm.envOr("DENS_FEE_LEN3", uint256(0.05 ether));
        uint256 feeLen4 = vm.envOr("DENS_FEE_LEN4", uint256(0.01 ether));
        uint256 defaultFee = vm.envOr("DENS_DEFAULT_FEE", uint256(0.0005 ether));
        address superToken = vm.envOr("DENS_SUPER_TOKEN", address(0));
        address cfaForwarder = vm.envOr(
            "DENS_CFA_FORWARDER", superToken == address(0) ? address(0) : SUPERFLUID_CFA_FORWARDER
        );

        vm.startBroadcast();
        Create3Factory factory = _ensureFactory();
        nft = NameNFT(
            _deployCreate3(
                factory,
                "NameNFT",
                abi.encodePacked(
                    type(NameNFT).creationCode,
                    abi.encode(
                        tld,
                        feeLen1,
                        feeLen2,
                        feeLen3,
                        feeLen4,
                        defaultFee,
                        cfaForwarder,
                        superToken
                    )
                )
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
        console.log("streaming enabled  :", nft.isStreamingEnabled());
        console.log("SUPER_TOKEN        :", nft.SUPER_TOKEN());
        console.log("CFA_FORWARDER      :", address(nft.CFA_FORWARDER()));
        console.log("getFee(1) (wei)    :", nft.getFee(1));
        console.log("getFee(2) (wei)    :", nft.getFee(2));
        console.log("getFee(3) (wei)    :", nft.getFee(3));
        console.log("getFee(4) (wei)    :", nft.getFee(4));
        console.log("getFee(5+) (wei)   :", nft.getFee(5));
    }
}
