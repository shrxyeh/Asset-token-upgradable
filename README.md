# AssetToken: Upgradeable Tokenized Financial Asset

## Overview

This project implements a production-grade upgradeable smart contract for tokenizing financial assets on the Ethereum blockchain. Built for Xaults' next-generation financial infrastructure, it demonstrates how to safely evolve smart contract logic over time while preserving critical state and user balances.

The challenge was clear: create a tokenized asset that can adapt to changing business requirements without redeploying or migrating user data. In traditional software, updates are straightforward just deploy new code. With smart contracts, immutability is the default. This project solves that problem using the UUPS (Universal Upgradeable Proxy Standard) pattern, allowing the contract to evolve while keeping user balances and permissions intact.

## What Makes This Different

Unlike standard ERC-20 tokens that are forever locked in their initial state, this implementation separates *storage* from *logic*. Users interact with a proxy contract that holds all the data, while the actual business logic lives in an upgradeable implementation contract. When requirements change, we can deploy new logic without touching user data.

### The Journey from V1 to V2

**Version 1** establishes the foundation:
- ERC-20 compliant token with standard transfer and balance tracking
- Role-based access control (admins can upgrade, minters can create tokens)
- Supply cap of 1 million tokens to prevent unlimited inflation
- Custom error handling for better gas efficiency and clearer failure modes

**Version 2** adds critical safety features:
- Emergency pause capability for regulatory compliance or security incidents
- All V1 functionality preserved existing holders aren't affected
- Storage layout carefully verified to prevent data corruption

The proxy pattern works like a forwarding service:

```
┌──────────────────────────────────────┐
│            User Wallet               │
│  (holds tokens, initiates transfers) │
└──────────────┬───────────────────────┘
               │ All calls go here
               ▼
┌──────────────────────────────────────┐
│          ERC1967Proxy                │
│  • Holds ALL state (balances, roles) │
│  • Never changes address             │
│  • Forwards logic to implementation   │
└──────────────┬───────────────────────┘
               │ delegatecall
               ▼
┌──────────────────────────────────────┐
│    Implementation Contract           │
│  • AssetToken (V1) initially         │
│  • Can be upgraded to AssetTokenV2   │
│  • Pure logic, no state              │
└──────────────────────────────────────┘
```

When someone calls `transfer()`, the proxy receives it but executes the implementation's code *in the context of the proxy's storage*. This is the magic of `delegatecall` the implementation contract never touches its own storage, only the proxy's.

## Technology Stack

This project uses industry-standard tools chosen for security and developer experience:

- **Solidity ^0.8.23**: Latest stable compiler with modern safety features
- **Foundry**: Fast, native Solidity testing framework (no JavaScript required)
- **OpenZeppelin Contracts Upgradeable v5.5.0**: Battle-tested, audited implementations
- **UUPS Pattern**: Gas-efficient upgrades with logic in the implementation (vs. Transparent Proxy)


Before you begin, make sure you have:

- **Foundry installed**: Follow the [official installation guide](https://book.getfoundry.sh/getting-started/installation)
  ```bash
  curl -L https://foundry.paradigm.xyz | bash
  foundryup
  ```
- **Basic understanding** of Solidity and smart contracts
- **A terminal** and text editor of your choice

## Getting Started

### Installation & Setup

Let's get the project running on your machine:

1. **Navigate to the project directory:**
   ```bash
   cd xaults
   ```

2. **Install dependencies:**
   
   Foundry will fetch OpenZeppelin's upgradeable contracts and testing libraries:
   ```bash
   forge install
   ```
   
   This pulls in:
   - `openzeppelin-contracts-upgradeable@5.5.0` (UUPS, ERC20, AccessControl)
   - `forge-std` (testing utilities, console logging)

3. **Compile the contracts:**
   ```bash
   forge build
   ```
   
   You should see output confirming successful compilation of AssetToken and AssetTokenV2.

### Running Tests

The test suite validates the entire upgrade lifecycle, from initial deployment through V2 upgrade and pause functionality.

**Run all tests with detailed output:**
```bash
forge test -vvv
```

You should see 11 tests pass, including:
- ✅ Initial deployment and configuration
- ✅ Role-based access control enforcement
- ✅ Minting with supply cap validation
- ✅ Standard ERC-20 transfers
- ✅ Upgrade process maintaining state
- ✅ Pause functionality in V2
- ✅ Complete upgrade lifecycle

**Run the comprehensive upgrade test:**
```bash
forge test --match-test test_FullUpgradeLifecycle -vvvv
```

This test walks through the exact scenario required by the assignment:
1. Deploys V1 with 1M token max supply
2. Mints 100 tokens to a user
3. Upgrades to V2 (adding pause function)
4. Verifies the 100 token balance persists
5. Tests pause functionality blocks transfers

**Check test coverage:**
```bash
forge coverage
```

### Local Deployment

Want to deploy and interact with the contract? Here's how to run it on a local testnet.

**Step 1: Start a local Ethereum node**

In a separate terminal, run:
```bash
anvil
```

Anvil will spin up a local blockchain and display test accounts. You'll see something like:
```
Available Accounts
==================
(0) 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 (10000 ETH)
(1) 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 (10000 ETH)
...

Private Keys
==================
(0) 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
(1) 0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d
...
```

**Step 2: Configure environment variables**

In your project terminal:
```bash
export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
export ADMIN=0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
export MINTER=0x70997970C51812dc3A010C7d01b50e0d17dc79C8
```

**Step 3: Deploy V1**

```bash
forge script script/DeployAssetToken.s.sol:DeployAssetToken \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  -vvv
```

The script will output something like:
```
=== AssetToken Deployment ===
...
Implementation deployed at: 0x5FbDB2315678afecb367f032d93F642f64180aa3
Proxy deployed at: 0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512

Save these addresses for future interactions!
```

**Important**: Save the proxy address this is what you'll use for all interactions.

**Step 4: Upgrade to V2 (optional)**

To test the upgrade process:
```bash
export PROXY_ADDRESS=0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512  # Use your actual proxy address

forge script script/DeployAssetToken.s.sol:UpgradeToV2 \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  -vvv
```

## Interacting with the Contract

Once deployed, you can interact with the contract using Foundry's `cast` tool. Here are practical examples:

### Querying Token Information

```bash
# Check the token name
cast call $PROXY_ADDRESS "name()(string)" --rpc-url http://127.0.0.1:8545

# Check the token symbol  
cast call $PROXY_ADDRESS "symbol()(string)" --rpc-url http://127.0.0.1:8545

# View maximum supply cap
cast call $PROXY_ADDRESS "maxSupply()(uint256)" --rpc-url http://127.0.0.1:8545

# Check current circulating supply
cast call $PROXY_ADDRESS "totalSupply()(uint256)" --rpc-url http://127.0.0.1:8545

# Check any address's balance
cast call $PROXY_ADDRESS "balanceOf(address)(uint256)" $USER_ADDRESS --rpc-url http://127.0.0.1:8545
```

### Minting New Tokens

Only addresses with `MINTER_ROLE` can create new tokens:

```bash
# Mint 100 tokens to a user
cast send $PROXY_ADDRESS \
  "mint(address,uint256)" \
  0x70997970C51812dc3A010C7d01b50e0d17dc79C8 \
  100000000000000000000 \
  --private-key $MINTER_PRIVATE_KEY \
  --rpc-url http://127.0.0.1:8545
```

The transaction will fail with `MaxSupplyExceeded()` if you try to mint beyond the 1M token cap.

### Transferring Tokens

Standard ERC-20 transfers work as expected:

```bash
# Transfer 50 tokens to another address
cast send $PROXY_ADDRESS \
  "transfer(address,uint256)" \
  $RECIPIENT_ADDRESS \
  50000000000000000000 \
  --private-key $USER_PRIVATE_KEY \
  --rpc-url http://127.0.0.1:8545
```

### Using V2 Pause Features

After upgrading to V2, admins gain pause capabilities:

```bash
# Pause all transfers (admin only)
cast send $PROXY_ADDRESS \
  "pause()" \
  --private-key $ADMIN_PRIVATE_KEY \
  --rpc-url http://127.0.0.1:8545

# Check pause status
cast call $PROXY_ADDRESS "paused()(bool)" --rpc-url http://127.0.0.1:8545

# Resume transfers
cast send $PROXY_ADDRESS \
  "unpause()" \
  --private-key $ADMIN_PRIVATE_KEY \
  --rpc-url http://127.0.0.1:8545
```

### Verifying Roles

```bash
# Check if an address has minting privileges
cast call $PROXY_ADDRESS \
  "hasRole(bytes32,address)(bool)" \
  $(cast keccak "MINTER_ROLE") \
  $MINTER_ADDRESS \
  --rpc-url http://127.0.0.1:8545
```

## Understanding Storage Layout Safety

This is arguably the most critical aspect of upgradeable contracts. Get it wrong, and you can corrupt user data, lose balances, or break the entire system. Here's how we ensured safety.

### The Problem

In upgradeable contracts, the proxy stores all state variables, but the implementation defines *where* each variable lives (which storage slot). When you upgrade, the new implementation must read from the same slots the old one wrote to. If V2 puts `maxSupply` in slot 5 when V1 had it in slot 0, you'll read garbage data.

### Our Verification Process

I verified storage safety using Foundry's built-in inspection tools:

```bash
# Check V1's storage layout
forge inspect src/AssetToken.sol:AssetToken storage

# Check V2's storage layout
forge inspect src/AssetTokenV2.sol:AssetTokenV2 storage
```

**V1 Storage Layout:**
```
╭-----------+-------------+------+--------+-------+-------------------------------╮
| Name      | Type        | Slot | Offset | Bytes | Contract                      |
+=================================================================================+
| maxSupply | uint256     | 0    | 0      | 32    | src/AssetToken.sol:AssetToken |
|-----------+-------------+------+--------+-------+-------------------------------|
| __gap     | uint256[50] | 1    | 0      | 1600  | src/AssetToken.sol:AssetToken |
╰-----------+-------------+------+--------+-------+-------------------------------╯
```

**V2 Storage Layout:**
```
╭-----------+-------------+------+--------+-------+-----------------------------------╮
| Name      | Type        | Slot | Offset | Bytes | Contract                          |
+=====================================================================================+
| maxSupply | uint256     | 0    | 0      | 32    | src/AssetTokenV2.sol:AssetTokenV2 |
|-----------+-------------+------+--------+-------+-----------------------------------|
| __gap     | uint256[50] | 1    | 0      | 1600  | src/AssetTokenV2.sol:AssetTokenV2 |
|-----------+-------------+------+--------+-------+-----------------------------------|
| __gapV2   | uint256[50] | 51   | 0      | 1600  | src/AssetTokenV2.sol:AssetTokenV2 |
╰-----------+-------------+------+--------+-------+-----------------------------------╯
```

**What I verified:**
1. ✅ `maxSupply` stays in slot 0 in both versions
2. ✅ The original `__gap` (slots 1-50) is unchanged
3. ✅ V2 only *appends* new storage (`__gapV2` in slots 51-100)
4. ✅ No variables were inserted, reordered, or changed types

The OpenZeppelin upgradeable contracts (ERC20, AccessControl, Pausable) also follow ERC-7201 namespaced storage, which isolates their state into separate storage regions, preventing any collision with our custom variables.

### Safety Mechanisms Used

**1. Storage Gaps**

Both versions include 50-slot gaps (`__gap` and `__gapV2`). These are reserved slots for future additions *within that version*. If we wanted to add a `feeRate` variable to V1 logic, we'd reduce `__gap` to `uint256[49]` and use the freed slot. This prevents V2 from being shifted when V1 evolves.

**2. Append-Only Inheritance**

V2 inherits from V1 completely:
```solidity
contract AssetTokenV2 is AssetToken, PausableUpgradeable { ... }
```

This means V2's storage *starts* with all of V1's variables in the same order. Only then does it add Pausable's state and its own gap. Nothing gets inserted in the middle.

**3. Reinitializer Pattern**

V2 uses `reinitializer(2)` instead of `initializer`. This allows V2-specific setup (initializing the Pausable module) without re-running V1's initialization, which would fail since V1 state is already set.

### Why This Matters

During testing, I verified that after upgrading from V1 to V2:
- User balances remain intact (100 tokens stayed 100 tokens)
- The `maxSupply` cap is still enforced
- Admin and minter roles persist
- The token name and symbol don't change

If storage had collided, we'd see bizarre behavior maybe balances would become zero, or the max supply would read as some random number. The verification above proves that didn't happen.

## Production Deployment Guide

When you're ready to deploy to a live network (like Sepolia testnet or Ethereum mainnet):

**1. Prepare your environment:**
```bash
# Use a secure private key (hardware wallet recommended for mainnet)
export PRIVATE_KEY=<your_secure_private_key>
export ADMIN=<multisig_or_secure_admin_address>
export MINTER=<authorized_minter_address>

# Set your RPC endpoint
export RPC_URL=https://eth-sepolia.g.alchemy.com/v2/<your_key>
export ETHERSCAN_API_KEY=<your_etherscan_key>
```

**2. Deploy with contract verification:**
```bash
forge script script/DeployAssetToken.s.sol:DeployAssetToken \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY \
  -vvv
```

The `--verify` flag automatically uploads your source code to Etherscan, making the contract transparent and auditable.

## Security Considerations

### Admin Key Management

The `DEFAULT_ADMIN_ROLE` is powerful it can upgrade the entire contract logic. In production:
- **Never** use a single-key wallet as admin
- Use a multisig wallet (e.g., Gnosis Safe) requiring 3-of-5 signatures
- Consider adding a timelock, giving users notice before upgrades execute
- Rotate minter keys regularly

### Upgrade Best Practices

Before upgrading in production:
1. **Audit** the new implementation code
2. **Test** thoroughly on testnet with production-like data
3. **Verify** storage layout compatibility (as shown above)
4. **Simulate** the upgrade using Foundry's fork testing
5. **Monitor** after upgrade for unexpected behavior

### Role Separation

Keep roles separate:
- **Admin**: Highly secured, rarely used (only for upgrades and emergencies)
- **Minter**: Operational key for day-to-day token creation
- **Users**: Standard token holders with transfer rights

### Emergency Procedures

V2's pause mechanism is for emergencies only:
- Security incident detected
- Regulatory requirement
- Critical bug discovered

Pausing should be transparent and temporary. Consider emitting detailed events explaining why the contract was paused.

## Troubleshooting

### "Invalid initializer"
You're trying to initialize the implementation directly. Always interact with the proxy address, not the implementation.

### "Unauthorized" errors
Check that your address has the required role:
```bash
cast call $PROXY_ADDRESS "hasRole(bytes32,address)(bool)" <ROLE_HASH> <YOUR_ADDRESS>
```

### Tests fail with "EvmError: Revert"
Add more verbosity to see the actual revert reason:
```bash
forge test -vvvv
```

### Storage collision warnings
Never modify V1 variables after deployment. Only append new variables in new versions.

## Project Structure

```
xaults/
├── src/
│   ├── AssetToken.sol          # V1: ERC-20 with supply cap and roles
│   └── AssetTokenV2.sol        # V2: Adds pause/unpause capability
├── script/
│   └── DeployAssetToken.s.sol  # Deployment and upgrade scripts
├── test/
│   └── AssetToken.t.sol        # 11 comprehensive tests
├── lib/
│   ├── forge-std/              # Foundry testing framework
│   └── openzeppelin-contracts-upgradeable/  # v5.5.0
├── foundry.toml                # Compiler and optimizer settings
└── README.md                   # You are here
```

## License

MIT License
