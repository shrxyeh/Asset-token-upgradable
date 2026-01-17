// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Test} from "forge-std/Test.sol";
import {console2} from "forge-std/console2.sol";
import {AssetToken} from "../src/AssetToken.sol";
import {AssetTokenV2} from "../src/AssetTokenV2.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
/**
 * @title AssetTokenTest
 * @notice Comprehensive test suite for AssetToken upgradeable contract
 * @dev Tests V1 deployment, minting, upgrading to V2, and pause functionality
 */
contract AssetTokenTest is Test {
    AssetToken public tokenV1Implementation;
    AssetTokenV2 public tokenV2Implementation;
    ERC1967Proxy public proxy;
    AssetToken public tokenProxy;
    AssetTokenV2 public tokenProxyV2;

    address public admin;
    address public minter;
    address public user1;
    address public user2;

    string constant TOKEN_NAME = "Asset Token";
    string constant TOKEN_SYMBOL = "AST";
    uint256 constant MAX_SUPPLY = 1_000_000 * 1e18; // 1 million tokens with 18 decimals
    uint256 constant MINT_AMOUNT = 100 * 1e18; // 100 tokens

    event MaxSupplySet(uint256 maxSupply);
    event Minted(address indexed to, uint256 amount, address indexed by);
    event UpgradedBy(address indexed admin, address indexed newImplementation);
    event RolesConfigured(address indexed admin, address indexed minter);

    function setUp() public {
        // Setup test addresses
        admin = makeAddr("admin");
        minter = makeAddr("minter");
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");

        // Deploy V1 implementation
        tokenV1Implementation = new AssetToken();
        
        // Prepare initialization data
        bytes memory initData = abi.encodeCall(
            AssetToken.initialize,
            (TOKEN_NAME, TOKEN_SYMBOL, MAX_SUPPLY, admin, minter)
        );

        // Deploy proxy with initialization
        proxy = new ERC1967Proxy(address(tokenV1Implementation), initData);
        
        // Wrap proxy in AssetToken interface
        tokenProxy = AssetToken(address(proxy));

        console2.log("V1 Implementation:", address(tokenV1Implementation));
        console2.log("Proxy:", address(proxy));
        console2.log("Admin:", admin);
        console2.log("Minter:", minter);
    }

    // ============ V1 Tests ============

    function test_Initialization() public view {
        assertEq(tokenProxy.name(), TOKEN_NAME, "Name mismatch");
        assertEq(tokenProxy.symbol(), TOKEN_SYMBOL, "Symbol mismatch");
        assertEq(tokenProxy.maxSupply(), MAX_SUPPLY, "MaxSupply mismatch");
        assertEq(tokenProxy.decimals(), 18, "Decimals mismatch");
        
        assertTrue(
            tokenProxy.hasRole(tokenProxy.DEFAULT_ADMIN_ROLE(), admin),
            "Admin role not granted"
        );
        assertTrue(
            tokenProxy.hasRole(tokenProxy.MINTER_ROLE(), minter),
            "Minter role not granted"
        );
    }

    function test_MintByMinter() public {
        vm.prank(minter);
        vm.expectEmit(true, true, false, true);
        emit Minted(user1, MINT_AMOUNT, minter);
        
        tokenProxy.mint(user1, MINT_AMOUNT);
        
        assertEq(tokenProxy.balanceOf(user1), MINT_AMOUNT, "Balance mismatch");
        assertEq(tokenProxy.totalSupply(), MINT_AMOUNT, "TotalSupply mismatch");
    }

    function test_MintRevertWhenNotMinter() public {
        vm.prank(user1);
        vm.expectRevert();
        tokenProxy.mint(user1, MINT_AMOUNT);
    }

    function test_MintRevertWhenMaxSupplyExceeded() public {
        vm.startPrank(minter);
        
        // Mint up to maxSupply
        tokenProxy.mint(user1, MAX_SUPPLY);
        
        // Attempt to mint more should revert
        vm.expectRevert(AssetToken.MaxSupplyExceeded.selector);
        tokenProxy.mint(user2, 1);
        
        vm.stopPrank();
    }

    function test_Transfer() public {
        // Mint tokens to user1
        vm.prank(minter);
        tokenProxy.mint(user1, MINT_AMOUNT);

        // Transfer from user1 to user2
        vm.prank(user1);
        tokenProxy.transfer(user2, 50 * 1e18);

        assertEq(tokenProxy.balanceOf(user1), 50 * 1e18, "User1 balance mismatch");
        assertEq(tokenProxy.balanceOf(user2), 50 * 1e18, "User2 balance mismatch");
    }

    function test_UpgradeRevertWhenNotAdmin() public {
        AssetTokenV2 newImpl = new AssetTokenV2();
        
        vm.prank(user1);
        vm.expectRevert();
        tokenProxy.upgradeToAndCall(address(newImpl), "");
    }

    // ============ Upgrade Tests ============

    function test_UpgradeToV2() public {
        // Mint tokens in V1
        vm.prank(minter);
        tokenProxy.mint(user1, MINT_AMOUNT);
        
        uint256 balanceBefore = tokenProxy.balanceOf(user1);
        assertEq(balanceBefore, MINT_AMOUNT, "Initial balance mismatch");

        // Deploy V2 implementation
        tokenV2Implementation = new AssetTokenV2();
        
        console2.log("V2 Implementation:", address(tokenV2Implementation));

        // Upgrade to V2 and call initializeV2
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());
        
        vm.prank(admin);
        vm.expectEmit(true, true, false, true);
        emit UpgradedBy(admin, address(tokenV2Implementation));
        
        tokenProxy.upgradeToAndCall(address(tokenV2Implementation), initV2Data);

        // Wrap proxy in AssetTokenV2 interface
        tokenProxyV2 = AssetTokenV2(address(proxy));

        // Verify storage preservation after upgrade
        assertEq(tokenProxyV2.balanceOf(user1), MINT_AMOUNT, "Balance not preserved after upgrade");
        assertEq(tokenProxyV2.name(), TOKEN_NAME, "Name not preserved");
        assertEq(tokenProxyV2.symbol(), TOKEN_SYMBOL, "Symbol not preserved");
        assertEq(tokenProxyV2.maxSupply(), MAX_SUPPLY, "MaxSupply not preserved");
        assertEq(tokenProxyV2.totalSupply(), MINT_AMOUNT, "TotalSupply not preserved");
        
        assertTrue(
            tokenProxyV2.hasRole(tokenProxyV2.DEFAULT_ADMIN_ROLE(), admin),
            "Admin role not preserved"
        );
        assertTrue(
            tokenProxyV2.hasRole(tokenProxyV2.MINTER_ROLE(), minter),
            "Minter role not preserved"
        );
    }

    function test_PauseAndUnpause() public {
        // Upgrade to V2
        tokenV2Implementation = new AssetTokenV2();
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());
        
        vm.prank(admin);
        tokenProxy.upgradeToAndCall(address(tokenV2Implementation), initV2Data);
        
        tokenProxyV2 = AssetTokenV2(address(proxy));

        // Mint tokens to user1
        vm.prank(minter);
        tokenProxyV2.mint(user1, MINT_AMOUNT);

        // Pause contract
        vm.prank(admin);
        tokenProxyV2.pause();
        
        assertTrue(tokenProxyV2.paused(), "Contract not paused");

        // Attempt transfer while paused - should revert
        vm.prank(user1);
        vm.expectRevert(abi.encodeWithSignature("EnforcedPause()"));
        tokenProxyV2.transfer(user2, 10 * 1e18);

        // Unpause
        vm.prank(admin);
        tokenProxyV2.unpause();
        
        assertFalse(tokenProxyV2.paused(), "Contract still paused");

        // Transfer should work after unpause
        vm.prank(user1);
        tokenProxyV2.transfer(user2, 10 * 1e18);
        
        assertEq(tokenProxyV2.balanceOf(user2), 10 * 1e18, "Transfer failed after unpause");
    }

    function test_MintRevertWhenPaused() public {
        // Upgrade to V2
        tokenV2Implementation = new AssetTokenV2();
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());
        
        vm.prank(admin);
        tokenProxy.upgradeToAndCall(address(tokenV2Implementation), initV2Data);
        
        tokenProxyV2 = AssetTokenV2(address(proxy));

        // Pause contract
        vm.prank(admin);
        tokenProxyV2.pause();

        // Attempt to mint while paused - should revert
        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSignature("EnforcedPause()"));
        tokenProxyV2.mint(user1, MINT_AMOUNT);
    }

    function test_PauseRevertWhenNotAdmin() public {
        // Upgrade to V2
        tokenV2Implementation = new AssetTokenV2();
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());
        
        vm.prank(admin);
        tokenProxy.upgradeToAndCall(address(tokenV2Implementation), initV2Data);
        
        tokenProxyV2 = AssetTokenV2(address(proxy));

        // Non-admin tries to pause
        vm.prank(user1);
        vm.expectRevert();
        tokenProxyV2.pause();
    }

    function test_FullUpgradeLifecycle() public {
        console2.log("\n=== Full Upgrade Lifecycle Test ===");
        
        // Step 1: Deploy V1 
        console2.log("Step 1: V1 deployed via proxy");
        console2.log("  MaxSupply:", tokenProxy.maxSupply() / 1e18, "tokens");

        // Step 2: Mint 100 tokens to user1
        vm.prank(minter);
        tokenProxy.mint(user1, MINT_AMOUNT);
        console2.log("Step 2: Minted", MINT_AMOUNT / 1e18, "tokens to user1");
        assertEq(tokenProxy.balanceOf(user1), MINT_AMOUNT, "Step 2 failed");

        // Step 3: Upgrade to V2
        tokenV2Implementation = new AssetTokenV2();
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());
        
        vm.prank(admin);
        tokenProxy.upgradeToAndCall(address(tokenV2Implementation), initV2Data);
        
        tokenProxyV2 = AssetTokenV2(address(proxy));
        console2.log("Step 3: Upgraded to V2");

        // Step 4: Verify balance preserved (100 tokens)
        uint256 balanceAfterUpgrade = tokenProxyV2.balanceOf(user1);
        console2.log("Step 4: User1 balance after upgrade:", balanceAfterUpgrade / 1e18, "tokens");
        assertEq(balanceAfterUpgrade, MINT_AMOUNT, "Step 4 failed - balance not preserved");

        // Step 5: Pause and verify transfers revert
        vm.prank(admin);
        tokenProxyV2.pause();
        console2.log("Step 5: Paused contract");

        vm.prank(user1);
        vm.expectRevert(abi.encodeWithSignature("EnforcedPause()"));
        tokenProxyV2.transfer(user2, 10 * 1e18);
        console2.log("  Transfer correctly reverted when paused");

    }
}
