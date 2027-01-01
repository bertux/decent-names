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

    function _nameNftInitCode(string memory tld, uint256 defaultFee)
        internal
        pure
        returns (bytes memory)
    {
        return abi.encodePacked(
            type(NameNFT).creationCode,
            abi.encode(
                tld, 0.5 ether, 0.1 ether, 0.05 ether, 0.01 ether, defaultFee, address(0), address(0)
            )
        );
    }

    function test_DeployMatchesPredictionAndWorks() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        address predicted = factory.getDeployed(alice, salt);

        vm.prank(alice);
        address deployed = factory.deploy(salt, _nameNftInitCode("avax", 0.0005 ether));

        assertEq(deployed, predicted);
        assertEq(NameNFT(deployed).tld(), "avax");
        assertEq(NameNFT(deployed).getFee(5), 0.0005 ether);
    }

    function test_SameAddressRegardlessOfConstructorArgs() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        uint256 snap = vm.snapshotState();

        vm.prank(alice);
        address avaxAddr = factory.deploy(salt, _nameNftInitCode("avax", 0.0005 ether));
        assertEq(NameNFT(avaxAddr).tld(), "avax");
        assertEq(NameNFT(avaxAddr).getFee(5), 0.0005 ether);

        vm.revertToState(snap);

        vm.prank(alice);
        address ethAddr = factory.deploy(salt, _nameNftInitCode("eth", 0.002 ether));
        assertEq(NameNFT(ethAddr).tld(), "eth");
        assertEq(NameNFT(ethAddr).getFee(5), 0.002 ether);
        assertEq(avaxAddr, ethAddr, "CREATE3 address must not depend on constructor args");
    }

    function test_SaltsAreNamespacedBySender() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");

        vm.prank(alice);
        address aliceAddr = factory.deploy(salt, _nameNftInitCode("avax", 0.0005 ether));

        vm.prank(bob);
        address bobAddr = factory.deploy(salt, _nameNftInitCode("avax", 0.0005 ether));

        assertTrue(aliceAddr != bobAddr, "different senders cannot collide or front-run");
        assertEq(aliceAddr, factory.getDeployed(alice, salt));
        assertEq(bobAddr, factory.getDeployed(bob, salt));
    }

    function test_RevertOnDuplicateSaltForSameSender() public {
        bytes32 salt = keccak256("growecosystems:NameNFT");
        bytes memory code = _nameNftInitCode("avax", 0.0005 ether);

        vm.prank(alice);
        factory.deploy(salt, code);

        vm.prank(alice);
        vm.expectRevert(CREATE3.DeploymentFailed.selector);
        factory.deploy(salt, code);
    }
}
