// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {AssetToken} from "./AssetToken.sol";
import {PausableUpgradeable} from "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";

/**
 * @title AssetTokenV2
 * @notice V2 upgrade of AssetToken adding pause/unpause functionality
 * @dev Extends AssetToken (V1) with transfer pausing capability
 */
contract AssetTokenV2 is AssetToken, PausableUpgradeable {
    
    /// @custom:storage-location erc7201:openzeppelin.storage.AssetTokenV2
    /// @dev Storage gap for future upgrades (50 slots reserved for V2)
    uint256[50] private __gapV2;

    /**
     * @notice Initializes V2-specific functionality (Pausable)
     * @dev Uses reinitializer(2) to allow re-initialization after V1
     * @dev Must be called after upgrading from V1 to V2
     */
    function initializeV2() external reinitializer(2) {
        __Pausable_init();
    }

    /**
     * @notice Pauses all token transfers
     * @dev Only callable by addresses with DEFAULT_ADMIN_ROLE
     */
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    /**
     * @notice Unpauses token transfers
     * @dev Only callable by addresses with DEFAULT_ADMIN_ROLE
     */
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    /**
     * @notice Override of ERC20 _update to enforce pause functionality
     * @dev Blocks all transfers when contract is paused
     * @param from Address tokens are transferred from
     * @param to Address tokens are transferred to
     * @param value Amount of tokens transferred
     */
    function _update(address from, address to, uint256 value)
        internal
        virtual
        override
        whenNotPaused
    {
        super._update(from, to, value);
    }
}
