// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";
import {Create3Factory} from "../src/Create3Factory.sol";

/// @notice Shared base script that deploys (once per chain, via Safe Singleton Factory CREATE2)
///         and reuses the minimal Solady `Create3Factory` for deterministic CREATE3 deployments.
abstract contract Create3Deployer is Script {
    /// @dev Safe Singleton Factory (configured as `create2_deployer` in foundry.toml).
    address internal constant SAFE_SINGLETON_FACTORY = 0x914d7Fec6aaC8cd542e72Bca78B30650d45643d7;

    /// @dev Salt used to deploy `Create3Factory` via Safe Singleton Factory (CREATE2).
    bytes32 public constant FACTORY_SALT = keccak256("growecosystems");

    /// @notice Predicts the deterministic CREATE2 address of `Create3Factory`.
    function predictFactoryAddress() public pure returns (address) {
        bytes32 initCodeHash = keccak256(type(Create3Factory).creationCode);
        return address(
            uint160(
                uint256(
                    keccak256(
                        abi.encodePacked(
                            bytes1(0xff), SAFE_SINGLETON_FACTORY, FACTORY_SALT, initCodeHash
                        )
                    )
                )
            )
        );
    }

    /// @dev Derives a per-contract CREATE3 salt from the prefix (`DENS_SALT`, default "growecosystems").
    function _saltFor(string memory contractName) internal view returns (bytes32) {
        string memory prefix = vm.envOr("DENS_SALT", string("growecosystems"));
        return keccak256(abi.encodePacked(prefix, ":", contractName));
    }

    /// @dev Ensures `Create3Factory` exists at its deterministic Safe Singleton CREATE2 address.
    ///      Must be called inside an active `vm.startBroadcast()` block.
    function _ensureFactory() internal returns (Create3Factory factory) {
        address predicted = predictFactoryAddress();
        if (predicted.code.length == 0) {
            factory = new Create3Factory{salt: FACTORY_SALT}();
            require(address(factory) == predicted, "unexpected Create3Factory address");
        } else {
            factory = Create3Factory(predicted);
        }
    }

    /// @dev Deploys `creationCode` via `Create3Factory` using the per-contract salt.
    ///      Must be called inside an active `vm.startBroadcast()` block.
    function _deployCreate3(Create3Factory factory, string memory contractName, bytes memory creationCode)
        internal
        returns (address)
    {
        return factory.deploy(_saltFor(contractName), creationCode);
    }
}
