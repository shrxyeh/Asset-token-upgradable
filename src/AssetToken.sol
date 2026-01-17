// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {ERC20Upgradeable} from "@openzeppelin/contracts-upgradeable/token/ERC20/ERC20Upgradeable.sol";
import {AccessControlUpgradeable} from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/**
 * @title AssetToken (V1)
 * @notice UUPS upgradeable ERC-20 token representing a tokenized financial asset
 * @dev Implements role-based access control with maxSupply cap
 */
contract AssetToken is 
    Initializable,
    ERC20Upgradeable, 
    AccessControlUpgradeable, 
    UUPSUpgradeable 
{
    /// @notice Role identifier for minting tokens
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    /// @notice Maximum supply cap for the token
    uint256 public maxSupply;

    /// @custom:storage-location erc7201:openzeppelin.storage.AssetToken
    /// @dev Storage gap for future upgrades (50 slots reserved)
    uint256[50] private __gap;

    // ============ Errors ============

    /// @notice Thrown when attempting to mint beyond maxSupply
    error MaxSupplyExceeded();

    // ============ Events ============

    /// @notice Emitted when maxSupply is set during initialization
    event MaxSupplySet(uint256 maxSupply);

    /// @notice Emitted when tokens are minted
    event Minted(address indexed to, uint256 amount, address indexed by);

    /// @notice Emitted when contract is upgraded
    event UpgradedBy(address indexed admin, address indexed newImplementation);

    /// @notice Emitted when roles are configured
    event RolesConfigured(address indexed admin, address indexed minter);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @notice Initializes the upgradeable token contract
     * @param name_ Token name
     * @param symbol_ Token symbol
     * @param maxSupply_ Maximum token supply (considering 18 decimals)
     * @param admin Address to receive DEFAULT_ADMIN_ROLE
     * @param minter Address to receive MINTER_ROLE
     */
    function initialize(
        string memory name_,
        string memory symbol_,
        uint256 maxSupply_,
        address admin,
        address minter
    ) public initializer {
        __ERC20_init(name_, symbol_);
        __AccessControl_init();

        maxSupply = maxSupply_;
        emit MaxSupplySet(maxSupply_);

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(MINTER_ROLE, minter);

        emit RolesConfigured(admin, minter);
    }

    /**
     * @notice Mints new tokens to a specified address
     * @dev Only callable by addresses with MINTER_ROLE
     * @dev Reverts if minting would exceed maxSupply
     * @param to Address to receive the minted tokens
     * @param amount Amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        if (totalSupply() + amount > maxSupply) {
            revert MaxSupplyExceeded();
        }

        _mint(to, amount);
        emit Minted(to, amount, msg.sender);
    }

    /**
     * @notice Authorizes an upgrade to a new implementation
     * @dev Only callable by addresses with DEFAULT_ADMIN_ROLE
     * @param newImplementation Address of the new implementation contract
     */
    function _authorizeUpgrade(address newImplementation) 
        internal 
        override 
        onlyRole(DEFAULT_ADMIN_ROLE) 
    {
        emit UpgradedBy(msg.sender, newImplementation);
    }
}
