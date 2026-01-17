// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script} from "forge-std/Script.sol";
import {console2} from "forge-std/console2.sol";
import {AssetToken} from "../src/AssetToken.sol";
import {AssetTokenV2} from "../src/AssetTokenV2.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

/**
 * @title DeployAssetToken
 * @notice Deployment script for AssetToken V1 with UUPS proxy
 * @dev Deploys implementation, proxy, initializes token, and sets up roles
 */
contract DeployAssetToken is Script {
    // Token configuration constants
    string constant TOKEN_NAME = "Asset Token";
    string constant TOKEN_SYMBOL = "AST";
    uint256 constant MAX_SUPPLY = 1_000_000 * 1e18; // 1 million tokens
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address admin = vm.envAddress("ADMIN");
        address minter = vm.envAddress("MINTER");

        console2.log("\n=== AssetToken Deployment ===");
        console2.log("Deployer:", vm.addr(deployerPrivateKey));
        console2.log("Admin:", admin);
        console2.log("Minter:", minter);
        console2.log("Token Name:", TOKEN_NAME);
        console2.log("Token Symbol:", TOKEN_SYMBOL);
        console2.log("Max Supply:", MAX_SUPPLY / 1e18, "tokens");
        console2.log("");

        vm.startBroadcast(deployerPrivateKey);

        // Step 1: Deploy AssetToken implementation
        console2.log("Step 1: Deploying AssetToken V1 implementation...");
        AssetToken implementation = new AssetToken();
        console2.log("  Implementation deployed at:", address(implementation));

        // Step 2: Prepare initialization data
        bytes memory initData = abi.encodeCall(
            AssetToken.initialize,
            (TOKEN_NAME, TOKEN_SYMBOL, MAX_SUPPLY, admin, minter)
        );

        // Step 3: Deploy ERC1967Proxy
        console2.log("Step 2: Deploying ERC1967Proxy...");
        ERC1967Proxy proxy = new ERC1967Proxy(address(implementation), initData);
        console2.log("  Proxy deployed at:", address(proxy));

        // Step 4: Wrap proxy for interaction
        AssetToken token = AssetToken(address(proxy));

        // Step 5: Verify initialization
        console2.log("Step 3: Verifying initialization...");
        console2.log("  Token Name:", token.name());
        console2.log("  Token Symbol:", token.symbol());
        console2.log("  Max Supply:", token.maxSupply() / 1e18, "tokens");
        console2.log("  Decimals:", token.decimals());

        // Step 6: Verify roles
        console2.log("Step 4: Verifying roles...");
        bool adminHasRole = token.hasRole(token.DEFAULT_ADMIN_ROLE(), admin);
        bool minterHasRole = token.hasRole(token.MINTER_ROLE(), minter);
        
        console2.log("  Admin has DEFAULT_ADMIN_ROLE:", adminHasRole);
        console2.log("  Minter has MINTER_ROLE:", minterHasRole);

        require(adminHasRole, "Admin role not granted");
        require(minterHasRole, "Minter role not granted");

        vm.stopBroadcast();

        console2.log("\n=== Deployment Successful ===");
        console2.log("Implementation:", address(implementation));
        console2.log("Proxy (Token):", address(proxy));
        console2.log("\nSave these addresses for future interactions!");
        console2.log("");
    }
}

/**
 * @title UpgradeToV2
 * @notice Script to upgrade AssetToken from V1 to V2
 * @dev Requires PROXY_ADDRESS in environment
 */
contract UpgradeToV2 is Script {
    function run() external {
        // Read configuration
        uint256 adminPrivateKey = vm.envUint("PRIVATE_KEY");
        address proxyAddress = vm.envAddress("PROXY_ADDRESS");

        console2.log("\n=== AssetToken Upgrade to V2 ===");
        console2.log("Admin:", vm.addr(adminPrivateKey));
        console2.log("Proxy Address:", proxyAddress);

        vm.startBroadcast(adminPrivateKey);

        // Deploy V2 implementation
        console2.log("Step 1: Deploying AssetTokenV2 implementation...");
        AssetTokenV2 implementationV2 = new AssetTokenV2();
        console2.log("  V2 Implementation deployed at:", address(implementationV2));

        // Prepare V2 initialization data
        bytes memory initV2Data = abi.encodeCall(AssetTokenV2.initializeV2, ());

        // Upgrade proxy
        console2.log("Step 2: Upgrading proxy to V2...");
        AssetToken token = AssetToken(proxyAddress);
        token.upgradeToAndCall(address(implementationV2), initV2Data);
        console2.log("  Upgrade successful!");

        // Verify upgrade
        AssetTokenV2 tokenV2 = AssetTokenV2(proxyAddress);
        console2.log("Step 3: Verifying upgrade...");
        console2.log("  Token Name:", tokenV2.name());
        console2.log("  Token Symbol:", tokenV2.symbol());
        console2.log("  Max Supply:", tokenV2.maxSupply() / 1e18, "tokens");
        console2.log("  Paused:", tokenV2.paused());

        vm.stopBroadcast();

        console2.log("\n=== Upgrade Successful ===");
        console2.log("V2 Implementation:", address(implementationV2));
        console2.log("Proxy (unchanged):", proxyAddress);
        console2.log("");
    }
}
