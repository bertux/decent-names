// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test} from "forge-std/Test.sol";
import {CREATE3} from "solady/utils/CREATE3.sol";
import {Create3Factory} from "../src/Create3Factory.sol";
import {NameNFT} from "../src/NameNFT.sol";

contract Create3FactoryTest is Test {
    Create3Factory factory;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        factory = new Create3Factory();
    }

    function test_DeployMatchesPredictionAndWorks() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        address predicted = factory.getDeployed(alice, salt);

        vm.prank(alice);
        address deployed = factory.deploy(
            salt, abi.encodePacked(type(NameNFT).creationCode, abi.encode("avax"))
        );

        assertEq(deployed, predicted);
        assertEq(NameNFT(deployed).tld(), "avax");
    }

    function test_SameAddressRegardlessOfConstructorArgs() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        uint256 snap = vm.snapshotState();

        vm.prank(alice);
        address avaxAddr = factory.deploy(
            salt, abi.encodePacked(type(NameNFT).creationCode, abi.encode("avax"))
        );
        assertEq(NameNFT(avaxAddr).tld(), "avax");

        vm.revertToState(snap);

        vm.prank(alice);
        address ethAddr = factory.deploy(
            salt, abi.encodePacked(type(NameNFT).creationCode, abi.encode("eth"))
        );
        assertEq(NameNFT(ethAddr).tld(), "eth");
        assertEq(avaxAddr, ethAddr, "CREATE3 address must not depend on constructor args");
    }

    function test_SaltsAreNamespacedBySender() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");

        vm.prank(alice);
        address aliceAddr = factory.deploy(
            salt, abi.encodePacked(type(NameNFT).creationCode, abi.encode("avax"))
        );

        vm.prank(bob);
        address bobAddr = factory.deploy(
            salt, abi.encodePacked(type(NameNFT).creationCode, abi.encode("avax"))
        );

        assertTrue(aliceAddr != bobAddr, "different senders cannot collide or front-run");
        assertEq(aliceAddr, factory.getDeployed(alice, salt));
        assertEq(bobAddr, factory.getDeployed(bob, salt));
    }

    function test_RevertOnDuplicateSaltForSameSender() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        bytes memory code = abi.encodePacked(type(NameNFT).creationCode, abi.encode("avax"));

        vm.prank(alice);
        factory.deploy(salt, code);

        vm.prank(alice);
        vm.expectRevert(CREATE3.DeploymentFailed.selector);
        factory.deploy(salt, code);
    }
}
