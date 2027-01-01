// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {CREATE3} from "solady/utils/CREATE3.sol";

/// @title Create3Factory
/// @notice Minimal, ownerless Solady CREATE3 factory with sender-namespaced salts.
/// @dev Deployed deterministically via the Safe Singleton Factory (CREATE2) so it lives at
///      the same address on every EVM chain. Because salts are hashed with `msg.sender`,
///      only the same deployer address can deploy to a given deterministic address.
contract Create3Factory {
    /// @notice Deploy `creationCode` deterministically using `(msg.sender, salt)`.
    function deploy(bytes32 salt, bytes memory creationCode)
        external
        payable
        returns (address deployed)
    {
        bytes32 namespacedSalt = keccak256(abi.encodePacked(msg.sender, salt));
        deployed = CREATE3.deployDeterministic(msg.value, creationCode, namespacedSalt);
    }

    /// @notice Predict the deterministic deployment address for `(deployer, salt)`.
    function getDeployed(address deployer, bytes32 salt) external view returns (address) {
        bytes32 namespacedSalt = keccak256(abi.encodePacked(deployer, salt));
        return CREATE3.predictDeterministicAddress(namespacedSalt);
    }
}
