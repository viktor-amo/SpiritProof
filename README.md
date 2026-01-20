# SpiritProof

A blockchain-based NFT authentication system for alcoholic beverage batches built on the Stacks blockchain. SpiritProof provides on-chain authentication for beverage batches while enforcing age verification compliance throughout the supply chain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Considerations](#security-considerations)
- [License](#license)

## Overview

SpiritProof addresses two critical challenges in the alcoholic beverage industry:

1. **Product Authentication**: Each beverage batch receives a unique NFT that serves as an immutable proof of authenticity, tracking the product from producer to consumer.

2. **Age Verification Compliance**: The system enforces age verification at every transfer point, ensuring regulatory compliance throughout the distribution chain.

The smart contract implements the SIP-009 NFT standard, making it compatible with the broader Stacks NFT ecosystem.

## Features

- **NFT-Based Batch Authentication**: Each alcoholic beverage batch is represented by a unique non-fungible token containing production metadata
- **Producer Authorization System**: Only authorized producers can mint batch NFTs, preventing counterfeit entries
- **Age Verification Integration**: Built-in age verification system that gates NFT transfers to verified users only
- **Custody Chain Tracking**: Complete transfer history maintained on-chain for regulatory compliance and supply chain transparency
- **Verifier Authorization**: Designated verifiers (retailers, distributors) can perform age verifications
- **Contract Pause Mechanism**: Emergency pause functionality for contract administration
- **Batch Authenticity Verification**: Public function to verify any batch's authenticity status

## Technical Specifications

| Specification | Details |
|--------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| NFT Standard | SIP-009 |
| Minimum Legal Age | 21 years (configurable) |
| Contract Version | 1.0.0 |

### Data Structures

**Batch Data**
- Producer principal
- Product name (up to 64 ASCII characters)
- Batch number (up to 32 ASCII characters)
- Production date
- Alcohol percentage (0-100)
- Volume in liters
- Authentication status
- Creation block height

**Age Verification Record**
- Verification status
- Verifier principal
- Verification block height
- Birth year

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/spiritproof.git
cd spiritproof
```

2. Navigate to the contract directory:
```bash
cd SpiritProof_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage

### Running Tests

Execute the test suite using Vitest:
```bash
npm test
```

### Interactive Console

Launch the Clarinet console for interactive testing:
```bash
clarinet console
```

### Example Interactions

**Add an authorized producer:**
```clarity
(contract-call? .SpiritProof add-producer 'ST1PRODUCER...)
```

**Mint a new batch:**
```clarity
(contract-call? .SpiritProof mint-batch
    "Premium Whiskey"
    "BATCH-2024-001"
    u20240115
    u40
    u1000)
```

**Verify a user's age:**
```clarity
(contract-call? .SpiritProof verify-age 'ST1USER... u1990)
```

**Transfer a batch NFT:**
```clarity
(contract-call? .SpiritProof transfer u1 tx-sender 'ST1RECIPIENT...)
```

**Check batch authenticity:**
```clarity
(contract-call? .SpiritProof verify-batch-authenticity u1)
```

## Contract Functions

### Admin Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `add-producer` | `(producer principal)` | Authorize a principal to mint batch NFTs |
| `remove-producer` | `(producer principal)` | Revoke producer authorization |
| `add-verifier` | `(verifier principal)` | Authorize a principal to verify ages |
| `remove-verifier` | `(verifier principal)` | Revoke verifier authorization |
| `set-contract-paused` | `(paused bool)` | Pause or unpause contract operations |

### Producer Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `mint-batch` | `(product-name string-ascii 64)`, `(batch-number string-ascii 32)`, `(production-date uint)`, `(alcohol-percentage uint)`, `(volume-liters uint)` | Mint a new batch NFT with metadata |

### Age Verification Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `verify-age` | `(user principal)`, `(birth-year uint)` | Record age verification for a user |
| `revoke-age-verification` | `(user principal)` | Remove a user's age verification |

### SIP-009 NFT Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `transfer` | `(batch-id uint)`, `(sender principal)`, `(recipient principal)` | Transfer batch NFT (requires age verification) |
| `get-owner` | `(batch-id uint)` | Get the owner of a batch NFT |
| `get-last-token-id` | - | Get the most recent token ID |
| `get-token-uri` | `(batch-id uint)` | Get the metadata URI for a batch |

### Read-Only Functions

| Function | Parameters | Description |
|----------|-----------|-------------|
| `is-authorized-producer` | `(producer principal)` | Check if principal is an authorized producer |
| `is-authorized-verifier` | `(verifier principal)` | Check if principal is an authorized verifier |
| `is-age-verified` | `(user principal)` | Check if user has verified age |
| `get-age-verification` | `(user principal)` | Get full age verification record |
| `get-batch-data` | `(batch-id uint)` | Get batch metadata |
| `verify-batch-authenticity` | `(batch-id uint)` | Verify a batch's authenticity |
| `get-batch-transfer-count` | `(batch-id uint)` | Get number of transfers for a batch |
| `get-transfer-record` | `(batch-id uint)`, `(transfer-index uint)` | Get specific transfer from custody chain |
| `is-contract-paused` | - | Check if contract is paused |
| `get-contract-owner` | - | Get the contract owner principal |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller lacks required authorization |
| u101 | `ERR-BATCH-NOT-FOUND` | Specified batch does not exist |
| u102 | `ERR-BATCH-ALREADY-EXISTS` | Batch with this ID already exists |
| u103 | `ERR-AGE-NOT-VERIFIED` | Recipient has not passed age verification |
| u104 | `ERR-INVALID-BATCH-DATA` | Invalid batch metadata provided |
| u105 | `ERR-TRANSFER-FAILED` | NFT transfer operation failed |
| u106 | `ERR-NOT-BATCH-OWNER` | Caller is not the batch owner |
| u107 | `ERR-VERIFIER-NOT-AUTHORIZED` | Caller is not an authorized verifier |

## Deployment

### Testnet Deployment

1. Configure your deployment wallet in `settings/Devnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Enable the SIP-009 trait implementation by uncommenting line 9 in the contract:
```clarity
(impl-trait 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9.nft-trait.nft-trait)
```

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized producers:
```clarity
(contract-call? .SpiritProof add-producer 'SP1PRODUCER...)
```

2. Add authorized verifiers (retailers, distributors):
```clarity
(contract-call? .SpiritProof add-verifier 'SP1VERIFIER...)
```

## Security Considerations

### Access Control

- **Contract Owner**: Only the deploying principal can add/remove producers and verifiers, and pause the contract
- **Producers**: Only authorized producers can mint batch NFTs
- **Verifiers**: Only authorized verifiers can perform age verifications
- **Transfers**: All NFT transfers require the recipient to have verified age status

### Important Notes

1. **Year Calculation**: The contract estimates the current year based on block height (approximately 144 blocks per day since 2021). For production use, consider integrating a trusted oracle for accurate date information.

2. **Age Verification Data**: Birth year data is stored on-chain. Ensure compliance with applicable privacy regulations (GDPR, CCPA, etc.) when implementing age verification workflows.

3. **Contract Pause**: The pause mechanism halts batch minting but does not prevent NFT transfers. This is by design to prevent locking user assets.

4. **Immutable Ownership**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is properly secured and managed.

5. **Token URI**: The metadata URI points to `https://spiritproof.io/api/batch/{id}`. Ensure this endpoint is operational and returns valid metadata before production deployment.

### Audit Recommendations

Before mainnet deployment:
- Conduct a formal security audit
- Test extensively on testnet with realistic scenarios
- Verify all authorization flows
- Test edge cases for age calculations near the minimum age boundary

## License

This project is licensed under the MIT License. See the LICENSE file for details.
