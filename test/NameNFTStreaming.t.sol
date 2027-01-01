// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test} from "forge-std/Test.sol";
import {NameNFT, ICFAv1Forwarder} from "../src/NameNFT.sol";

/// @dev Minimal mock of Superfluid's CFAv1Forwarder for deterministic unit testing.
contract MockCFAv1Forwarder is ICFAv1Forwarder {
    // token => sender => receiver => flowrate
    mapping(address => mapping(address => mapping(address => int96))) public flows;
    // token => sender => operator => authorized
    mapping(address => mapping(address => mapping(address => bool))) public operators;

    function setFlowrate(address token, address receiver, int96 flowrate) external returns (bool) {
        require(flowrate >= 0, "negative flowrate");
        flows[token][msg.sender][receiver] = flowrate;
        return true;
    }

    function grantPermissions(address token, address flowOperator) external returns (bool) {
        operators[token][msg.sender][flowOperator] = true;
        return true;
    }

    function revokePermissions(address token, address flowOperator) external returns (bool) {
        operators[token][msg.sender][flowOperator] = false;
        return true;
    }

    function getFlowrate(address token, address sender, address receiver)
        external
        view
        override
        returns (int96)
    {
        return flows[token][sender][receiver];
    }

    function setFlowrateFrom(address token, address sender, address receiver, int96 flowrate)
        external
        override
        returns (bool)
    {
        require(flowrate >= 0, "negative flowrate");
        require(operators[token][sender][msg.sender], "not operator");
        flows[token][sender][receiver] = flowrate;
        return true;
    }

    /// @dev Test helper to simulate liquidation / cancellation from outside.
    function forceSetFlowrate(address token, address sender, address receiver, int96 flowrate)
        external
    {
        flows[token][sender][receiver] = flowrate;
    }
}

contract NameNFTStreamingTest is Test {
    NameNFT public nft;
    MockCFAv1Forwarder public forwarder;
    address public superToken = makeAddr("AVAXx");
    address public vault;

    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    uint256 constant FEE_LEN1 = 0.5 ether;
    uint256 constant FEE_LEN2 = 0.1 ether;
    uint256 constant FEE_LEN3 = 0.05 ether;
    uint256 constant FEE_LEN4 = 0.01 ether;
    uint256 constant DEFAULT_FEE = 0.0005 ether;
    uint256 constant MIN_COMMITMENT_AGE = 60;

    function setUp() public {
        forwarder = new MockCFAv1Forwarder();
        nft = new NameNFT(
            "avax",
            FEE_LEN1,
            FEE_LEN2,
            FEE_LEN3,
            FEE_LEN4,
            DEFAULT_FEE,
            address(forwarder),
            superToken
        );
        vault = nft.FEE_VAULT();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    function _commitAndWait(string memory label, address owner, bytes32 secret) internal {
        bytes32 commitment = nft.makeCommitment(label, owner, secret);
        vm.prank(owner);
        nft.commit(commitment);
        vm.warp(block.timestamp + MIN_COMMITMENT_AGE + 1);
    }

    function test_Constructor_RevertZeroForwarderWithSuperToken() public {
        vm.expectRevert(NameNFT.InvalidSuperfluidConfig.selector);
        new NameNFT(
            "avax", FEE_LEN1, FEE_LEN2, FEE_LEN3, FEE_LEN4, DEFAULT_FEE, address(0), superToken
        );
    }

    function test_StreamingEnabledAndFlowRates() public view {
        assertTrue(nft.isStreamingEnabled());
        assertEq(address(nft.CFA_FORWARDER()), address(forwarder));
        assertEq(nft.SUPER_TOKEN(), superToken);

        // Verify ceiling division: rate * 365 days >= fee and (rate - 1) * 365 days < fee
        for (uint256 len = 1; len <= 5; ++len) {
            uint256 fee = nft.getFee(len);
            int96 rate = nft.getFlowRate(len);
            assertGt(rate, 0);
            assertGe(uint256(int256(rate)) * 365 days, fee);
            assertLt(uint256(int256(rate - 1)) * 365 days, fee);
        }
    }

    function test_Register_WithPreOpenedStream() public {
        bytes32 secret = keccak256("s1");
        _commitAndWait("alice", alice, secret);

        int96 rate = nft.getFlowRate(5);
        vm.prank(alice);
        forwarder.setFlowrate(superToken, vault, rate);

        uint256 aliceBalBefore = alice.balance;
        vm.prank(alice);
        // Even if ETH is accidentally sent, it is refunded in streaming mode
        uint256 tokenId = nft.reveal{value: 0.1 ether}("alice", secret);

        assertEq(nft.ownerOf(tokenId), alice);
        assertEq(alice.balance, aliceBalBefore, "accidental ETH refunded in streaming mode");
        assertEq(address(nft).balance, 0);
        assertEq(nft.requiredFlowRate(alice), rate);
        assertEq(nft.resolve(tokenId), alice);
        assertEq(nft.expiresAt(tokenId), 0);
        assertFalse(nft.isExpired(tokenId));
        assertFalse(nft.inGracePeriod(tokenId));
        assertFalse(nft.isAvailable("alice", 0));
    }

    function test_Register_WithOperatorPermissionAutoSetsStream() public {
        bytes32 secret = keccak256("s2");
        _commitAndWait("alice", alice, secret);

        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        vm.prank(alice);
        uint256 tokenId = nft.reveal("alice", secret);

        int96 expectedRate = nft.getFlowRate(5);
        assertEq(nft.ownerOf(tokenId), alice);
        assertEq(nft.requiredFlowRate(alice), expectedRate);
        assertEq(forwarder.getFlowrate(superToken, alice, nft.FEE_VAULT()), expectedRate);
    }

    function test_Register_RevertWithoutStreamOrPermission() public {
        bytes32 secret = keccak256("s3");
        _commitAndWait("alice", alice, secret);

        vm.prank(alice);
        vm.expectRevert(NameNFT.InsufficientFlowRate.selector);
        nft.reveal("alice", secret);
    }

    function test_MultiDomainAggregateFlowRate() public {
        int96 r1 = nft.getFlowRate(1);
        int96 r5 = nft.getFlowRate(5);

        // Register first name ("a") with exact r1
        bytes32 s1 = keccak256("s1");
        _commitAndWait("a", alice, s1);
        vm.prank(alice);
        forwarder.setFlowrate(superToken, vault, r1);
        vm.prank(alice);
        uint256 idA = nft.reveal("a", s1);

        // Second name ("alice") must fail with only r1 (cannot piggyback on first name's stream)
        bytes32 s2 = keccak256("s2");
        _commitAndWait("alice", alice, s2);
        vm.prank(alice);
        vm.expectRevert(NameNFT.InsufficientFlowRate.selector);
        nft.reveal("alice", s2);

        // Increasing stream to r1 + r5 succeeds
        vm.prank(alice);
        forwarder.setFlowrate(superToken, vault, r1 + r5);
        vm.prank(alice);
        uint256 idAlice = nft.reveal("alice", s2);

        assertEq(nft.requiredFlowRate(alice), r1 + r5);
        assertEq(nft.resolve(idA), alice);
        assertEq(nft.resolve(idAlice), alice);

        // Dropping stream below r1 + r5 immediately expires both
        vm.prank(alice);
        forwarder.setFlowrate(superToken, vault, r1);
        assertEq(nft.resolve(idA), address(0));
        assertEq(nft.resolve(idAlice), address(0));
        assertTrue(nft.isExpired(idA));
        assertTrue(nft.isExpired(idAlice));
    }

    function test_ImmediateExpiryAndSubdomainInvalidation() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("alice", alice, s1);
        vm.prank(alice);
        uint256 idAlice = nft.reveal("alice", s1);

        vm.prank(alice);
        nft.setPrimaryName(idAlice);
        vm.prank(alice);
        uint256 subId = nft.registerSubdomain("blog", idAlice);

        assertEq(nft.resolve(idAlice), alice);
        assertEq(nft.resolve(subId), alice);
        assertEq(nft.reverseResolve(alice), "alice.avax");

        // Stream stops (e.g. cancelled or liquidated)
        forwarder.forceSetFlowrate(superToken, alice, nft.FEE_VAULT(), 0);

        assertTrue(nft.isExpired(idAlice));
        assertFalse(nft.inGracePeriod(idAlice));
        assertTrue(nft.isAvailable("alice", 0));
        assertEq(nft.resolve(idAlice), address(0));
        assertEq(nft.resolve(subId), address(0));
        assertEq(nft.reverseResolve(alice), "");

        // Transfer of expired domain reverts
        vm.prank(alice);
        vm.expectRevert(NameNFT.Expired.selector);
        nft.transferFrom(alice, bob, idAlice);
    }

    function test_ReRegistrationOfExpiredDomainByAnotherUser() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));
        vm.prank(bob);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("alice", alice, s1);
        vm.prank(alice);
        uint256 tokenId = nft.reveal("alice", s1);
        vm.prank(alice);
        nft.setText(tokenId, "url", "https://alice.example");
        vm.prank(alice);
        uint256 oldSubId = nft.registerSubdomain("sub", tokenId);

        // Cannot be taken while Alice's stream is active
        bytes32 s2 = keccak256("s2");
        _commitAndWait("alice", bob, s2);
        vm.prank(bob);
        vm.expectRevert(NameNFT.AlreadyRegistered.selector);
        nft.reveal("alice", s2);

        // Alice's stream stops -> Bob can immediately register it
        forwarder.forceSetFlowrate(superToken, alice, nft.FEE_VAULT(), 0);
        vm.prank(bob);
        uint256 newId = nft.reveal("alice", s2);

        assertEq(newId, tokenId);
        assertEq(nft.ownerOf(tokenId), bob);
        assertEq(nft.requiredFlowRate(alice), 0, "old owner required flow rate decremented");
        assertEq(nft.requiredFlowRate(bob), nft.getFlowRate(5));
        assertEq(nft.text(tokenId, "url"), "", "old records cleared");
        assertEq(nft.resolve(oldSubId), address(0), "old subdomain stays invalidated");
    }

    function test_Release_DropsOneDomainAndAutoLowersStream() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("a", alice, s1);
        vm.prank(alice);
        uint256 idA = nft.reveal("a", s1);
        vm.prank(alice);
        uint256 oldSub = nft.registerSubdomain("sub", idA);

        bytes32 s2 = keccak256("s2");
        _commitAndWait("alice", alice, s2);
        vm.prank(alice);
        uint256 idAlice = nft.reveal("alice", s2);

        int96 r5 = nft.getFlowRate(5);
        assertEq(nft.requiredFlowRate(alice), nft.getFlowRate(1) + r5);

        // Alice releases expensive "a" -> required rate and stream auto-drop to r5
        vm.prank(alice);
        nft.release(idA);

        assertEq(nft.requiredFlowRate(alice), r5);
        assertEq(forwarder.getFlowrate(superToken, alice, nft.FEE_VAULT()), r5);
        assertTrue(nft.isAvailable("a", 0));
        assertEq(nft.resolve(idA), address(0));
        assertEq(nft.resolve(oldSub), address(0));
        assertEq(nft.resolve(idAlice), alice);

        // Re-registering "a" by Bob must NOT resurrect Alice's old subdomain
        vm.prank(bob);
        forwarder.grantPermissions(superToken, address(nft));
        bytes32 s3 = keccak256("s3");
        _commitAndWait("a", bob, s3);
        vm.prank(bob);
        nft.reveal("a", s3);
        assertEq(nft.resolve(oldSub), address(0), "epoch incremented across release");
    }

    function test_Release_WorksWhenStreamStoppedToSaveRemainingDomains() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("a", alice, s1);
        vm.prank(alice);
        uint256 idA = nft.reveal("a", s1);

        bytes32 s2 = keccak256("s2");
        _commitAndWait("alice", alice, s2);
        vm.prank(alice);
        uint256 idAlice = nft.reveal("alice", s2);

        // Stream stops completely -> both expired
        forwarder.forceSetFlowrate(superToken, alice, nft.FEE_VAULT(), 0);
        assertTrue(nft.isExpired(idAlice));

        // Alice releases "a" while underfunded, then restarts stream for only "alice"
        int96 r5 = nft.getFlowRate(5);
        vm.prank(alice);
        nft.release(idA);
        vm.prank(alice);
        forwarder.setFlowrate(superToken, vault, r5);

        assertFalse(nft.isExpired(idAlice));
        assertEq(nft.resolve(idAlice), alice);
    }

    function test_Transfer_RequiresRecipientFlowRateAndAdjustsBoth() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("alice", alice, s1);
        vm.prank(alice);
        uint256 tokenId = nft.reveal("alice", s1);

        // Transfer to Bob reverts if Bob neither streams enough nor granted operator permission
        vm.prank(alice);
        vm.expectRevert(NameNFT.InsufficientFlowRate.selector);
        nft.transferFrom(alice, bob, tokenId);

        // Once Bob grants permission, transfer succeeds, bumps Bob's stream, and lowers Alice's stream to 0
        vm.prank(bob);
        forwarder.grantPermissions(superToken, address(nft));

        vm.prank(alice);
        nft.transferFrom(alice, bob, tokenId);

        int96 r5 = nft.getFlowRate(5);
        assertEq(nft.ownerOf(tokenId), bob);
        assertEq(nft.requiredFlowRate(alice), 0);
        assertEq(nft.requiredFlowRate(bob), r5);
        assertEq(forwarder.getFlowrate(superToken, alice, nft.FEE_VAULT()), 0);
        assertEq(forwarder.getFlowrate(superToken, bob, nft.FEE_VAULT()), r5);
    }

    function test_Renew_RevertsInStreamingMode() public {
        vm.prank(alice);
        forwarder.grantPermissions(superToken, address(nft));

        bytes32 s1 = keccak256("s1");
        _commitAndWait("alice", alice, s1);
        vm.prank(alice);
        uint256 tokenId = nft.reveal("alice", s1);

        vm.prank(alice);
        vm.expectRevert(NameNFT.StreamingModeActive.selector);
        nft.renew{value: DEFAULT_FEE}(tokenId);
    }
}
