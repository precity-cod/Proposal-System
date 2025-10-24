# STXit Token (STXIT)

A comprehensive SIP-010 compliant fungible token implementation for the Stacks blockchain with enhanced security features and administrative controls.

## Overview

STXit Token is an advanced fungible token smart contract written in Clarity that implements the SIP-010 token standard while providing additional functionality for token management, security, and administrative control.

## Token Specifications

- **Token Name**: STXit Token
- **Symbol**: STXIT
- **Decimals**: 6
- **Initial Supply**: 1,000,000 STXIT (1,000,000,000,000 micro-STXIT)
- **Maximum Supply**: 10,000,000 STXIT (10,000,000,000,000 micro-STXIT)
- **Unit Conversion**: 1 STXIT = 1,000,000 micro-STXIT

## Core Features

### SIP-010 Standard Compliance
The contract implements all required SIP-010 functions for full compatibility with Stacks ecosystem wallets and applications:
- Token transfers with memo support
- Balance queries
- Supply tracking
- Token metadata (name, symbol, decimals, URI)

### Enhanced Functionality
- **Minting**: Contract owner can mint new tokens up to the maximum supply cap
- **Burning**: Token holders can burn their own tokens
- **Batch Transfers**: Efficiently transfer tokens to multiple recipients in a single transaction
- **Supply Management**: Tracks both total and circulating supply

### Security Features
- **Account Freezing**: Administrative ability to freeze/unfreeze specific accounts
- **Transfer Pause**: Emergency function to pause all transfers network-wide
- **Minting/Burning Controls**: Toggle minting and burning capabilities
- **Owner Protection**: Prevents freezing of contract owner and deployer accounts
- **Authorization Checks**: Comprehensive validation for all operations

## Public Functions

### Token Operations

#### transfer
```clarity
(transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
```
Transfer tokens from sender to recipient. Must be called by the sender or authorized caller.

**Requirements**:
- Transfers must not be paused
- Neither sender nor recipient can be frozen
- Amount must be greater than zero
- Sender must have sufficient balance
- Sender and recipient must be different

#### burn
```clarity
(burn (amount uint))
```
Burn tokens from the caller's balance, reducing total supply.

**Requirements**:
- Burning must be enabled
- Caller must have sufficient balance
- Account must not be frozen

#### transfer-many
```clarity
(transfer-many (recipients (list 200 {to: principal, amount: uint, memo: (optional (buff 34))})))
```
Execute multiple transfers in a single transaction (up to 200 recipients).

**Requirements**:
- Same requirements as individual transfers
- All transfers must succeed or entire operation fails

### Administrative Functions

#### mint
```clarity
(mint (amount uint) (recipient principal))
```
Mint new tokens to a recipient address. Only callable by contract owner.

**Requirements**:
- Caller must be contract owner
- Minting must be enabled
- New total supply must not exceed maximum supply
- Recipient must not be frozen

#### transfer-ownership
```clarity
(transfer-ownership (new-owner principal))
```
Transfer contract ownership to a new address.

**Requirements**:
- Caller must be current contract owner
- New owner must be different from current owner
- New owner must be a valid principal

#### set-token-uri
```clarity
(set-token-uri (new-uri (optional (string-utf8 256))))
```
Update the token metadata URI.

**Requirements**:
- Caller must be contract owner

#### set-account-frozen
```clarity
(set-account-frozen (account principal) (frozen bool))
```
Freeze or unfreeze a specific account.

**Requirements**:
- Caller must be contract owner
- Cannot freeze contract owner or deployer
- Account must be a valid principal

#### set-transfers-paused
```clarity
(set-transfers-paused (paused bool))
```
Pause or unpause all token transfers.

**Requirements**:
- Caller must be contract owner

#### set-minting-enabled
```clarity
(set-minting-enabled (enabled bool))
```
Enable or disable minting functionality.

**Requirements**:
- Caller must be contract owner

#### set-burning-enabled
```clarity
(set-burning-enabled (enabled bool))
```
Enable or disable burning functionality.

**Requirements**:
- Caller must be contract owner

## Read-Only Functions

### SIP-010 Standard Functions
- `get-name`: Returns token name
- `get-symbol`: Returns token symbol
- `get-decimals`: Returns number of decimals
- `get-balance (account principal)`: Returns balance of specified account
- `get-total-supply`: Returns total token supply
- `get-token-uri`: Returns token metadata URI

### Extended Read Functions
- `get-contract-owner`: Returns current contract owner address
- `get-circulating-supply`: Returns circulating supply
- `is-frozen (account principal)`: Check if account is frozen
- `are-transfers-paused`: Check if transfers are paused
- `is-minting-enabled`: Check if minting is enabled
- `is-burning-enabled`: Check if burning is enabled
- `get-max-supply`: Returns maximum supply cap
- `get-transaction-count`: Returns total number of transactions
- `get-balances (accounts (list 100 principal))`: Batch query for multiple account balances
- `get-token-info`: Returns comprehensive token information summary

### Utility Functions
- `to-micro-stxit (amount uint)`: Convert STXIT to micro-STXIT
- `from-micro-stxit (micro-amount uint)`: Convert micro-STXIT to STXIT

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u401 | ERR-UNAUTHORIZED | Caller is not authorized for this operation |
| u402 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u403 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u404 | ERR-INVALID-SENDER | Invalid sender address |
| u405 | ERR-INVALID-RECIPIENT | Invalid recipient address |
| u406 | ERR-TOKEN-ALREADY-INITIALIZED | Token already initialized |
| u407 | ERR-MINTING-DISABLED | Minting is currently disabled |
| u408 | ERR-BURNING-DISABLED | Burning is currently disabled |
| u409 | ERR-TRANSFER-PAUSED | Transfers are currently paused |
| u410 | ERR-ACCOUNT-FROZEN | Account is frozen |
| u411 | ERR-EXCEEDS-MAX-SUPPLY | Operation would exceed maximum supply |
| u412 | ERR-INVALID-PRINCIPAL | Invalid principal address |
| u413 | ERR-CANNOT-FREEZE-OWNER | Cannot freeze contract owner |

## Events

The contract emits events for tracking and indexing purposes:

### transfer
Emitted on successful token transfers.
```clarity
{
  event: "transfer",
  sender: principal,
  recipient: principal,
  amount: uint,
  memo: (optional (buff 34)),
  block-height: uint,
  tx-id: uint
}
```

### mint
Emitted when new tokens are minted.
```clarity
{
  event: "mint",
  recipient: principal,
  amount: uint,
  new-total-supply: uint,
  block-height: uint
}
```

### burn
Emitted when tokens are burned.
```clarity
{
  event: "burn",
  burner: principal,
  amount: uint,
  new-total-supply: uint,
  block-height: uint
}
```

### ownership-transferred
Emitted when contract ownership is transferred.
```clarity
{
  event: "ownership-transferred",
  previous-owner: principal,
  new-owner: principal,
  block-height: uint
}
```

### account-frozen-status-changed
Emitted when an account's frozen status changes.
```clarity
{
  event: "account-frozen-status-changed",
  account: principal,
  frozen: bool,
  block-height: uint
}
```

### transfers-paused-status-changed
Emitted when transfer pause status changes.
```clarity
{
  event: "transfers-paused-status-changed",
  paused: bool,
  block-height: uint
}
```

## Deployment

### Prerequisites
- Stacks blockchain testnet or mainnet access
- Clarity CLI or Clarinet for development and testing
- STX tokens for deployment gas fees

### Deployment Steps

1. Review and customize token parameters if needed (name, symbol, supply)
2. Deploy the contract to testnet for testing
3. Verify all functions work as expected
4. Perform security audit
5. Deploy to mainnet
6. Verify contract on explorer

### Initial State
Upon deployment:
- Contract deployer becomes the contract owner
- Initial supply is minted to deployer's address
- All features (minting, burning, transfers) are enabled
- No accounts are frozen
- Token URI is set to default value