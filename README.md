# VaultGuard

A decentralized oracle network for scoring digital asset custody providers, assigning high-security reputation tokens based on on-chain proofs.

## Overview

VaultGuard is a Clarity smart contract deployed on the Stacks blockchain that creates a trustless reputation system for digital asset custody providers. Through a network of registered oracles, custody providers are evaluated based on verifiable on-chain proofs covering security audits, insurance, compliance certifications, and cryptographic security measures.

The system incentivizes honest oracle participation by rewarding validators with fungible reputation tokens, while custody providers earn tokens proportional to their finalized reputation scores.

## Features

- **Decentralized Oracle Network**: Multiple independent oracles submit proof validations to ensure unbiased scoring
- **On-Chain Proof Verification**: Support for multiple proof types including security audits, insurance proofs, compliance certifications, cold storage proofs, and multisig proofs
- **Reputation Token Economy**: Fungible reputation tokens (FT) awarded to both oracles for validations and providers based on scores
- **Minimum Validation Threshold**: Requires at least 3 oracle validations before finalizing a provider's reputation score
- **Tamper-Proof Records**: All submissions and scores permanently recorded on the Stacks blockchain
- **Configurable Proof Types**: Contract owner can add or remove valid proof types as industry standards evolve
- **Oracle Management**: Full lifecycle management including registration, activation, and deactivation of oracles

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Token Standard | Fungible Token (SIP-010 compatible) |
| Minimum Validations | 3 |
| Maximum Score | 100 |
| Tokens Per Validation | 10 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-oracle | Caller is not a registered/active oracle |
| u102 | err-provider-exists | Provider already registered |
| u103 | err-provider-not-found | Provider not found in registry |
| u104 | err-invalid-score | Score exceeds maximum of 100 |
| u105 | err-proof-already-submitted | Oracle already submitted proof for this provider |
| u106 | err-insufficient-proofs | Provider lacks minimum required validations |
| u107 | err-oracle-exists | Oracle already registered |
| u108 | err-invalid-proof-type | Proof type not in valid types registry |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) (for mainnet/testnet deployment)
- Node.js v16+ (for testing utilities)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/VaultGuard.git
cd VaultGuard
```

2. Install Clarinet (if not installed):
```bash
# macOS
brew install clarinet

# Windows (using winget)
winget install clarinet

# Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v2.0.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin
```

3. Verify installation:
```bash
cd VaultGuard_contract
clarinet check
```

## Usage Examples

### Console Testing with Clarinet

Start the Clarinet console for interactive testing:

```bash
cd VaultGuard_contract
clarinet console
```

### Initialize Proof Types

Before using the contract, initialize the default proof types:

```clarity
(contract-call? .VaultGuard initialize-proof-types)
```

### Register an Oracle

```clarity
;; As contract owner, register a new oracle
(contract-call? .VaultGuard register-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Register a Custody Provider

```clarity
;; As contract owner, register a custody provider
(contract-call? .VaultGuard register-provider
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    "SecureVault Inc")
```

### Submit a Proof Validation (as Oracle)

```clarity
;; As a registered oracle, submit a proof validation
(contract-call? .VaultGuard submit-proof
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; provider
    u85                                          ;; score (0-100)
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; proof hash
    "security-audit")                            ;; proof type
```

### Finalize Provider Reputation

```clarity
;; As contract owner, after minimum validations are met
(contract-call? .VaultGuard finalize-reputation
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; provider
    u88)                                         ;; final score
```

### Query Provider Information

```clarity
;; Get provider details
(contract-call? .VaultGuard get-provider 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Get provider's reputation score
(contract-call? .VaultGuard get-provider-score 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Get validation count
(contract-call? .VaultGuard get-validation-count 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Check Reputation Token Balance

```clarity
(contract-call? .VaultGuard get-reputation-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-proof-types`
Initializes the default proof types. Must be called once by the contract owner after deployment.

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `register-oracle (oracle-address principal)`
Registers a new oracle in the network.

**Parameters**:
- `oracle-address`: Principal address of the oracle to register

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `deactivate-oracle (oracle-address principal)`
Deactivates an existing oracle, preventing further proof submissions.

**Parameters**:
- `oracle-address`: Principal address of the oracle to deactivate

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `register-provider (provider-address principal) (name (string-ascii 64))`
Registers a new custody provider for reputation scoring.

**Parameters**:
- `provider-address`: Principal address of the custody provider
- `name`: Display name of the provider (max 64 ASCII characters)

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `submit-proof (provider-address principal) (score uint) (proof-hash (buff 32)) (proof-type (string-ascii 32))`
Submits a proof validation for a custody provider. Mints 10 reputation tokens to the oracle.

**Parameters**:
- `provider-address`: Principal address of the provider being validated
- `score`: Reputation score (0-100)
- `proof-hash`: 32-byte hash of the proof document
- `proof-type`: Type of proof (must be in valid proof types registry)

**Access**: Active oracles only

**Returns**: `(response bool uint)`

---

#### `finalize-reputation (provider-address principal) (final-score uint)`
Finalizes the reputation score for a provider after minimum validations are met. Mints reputation tokens equal to the final score to the provider.

**Parameters**:
- `provider-address`: Principal address of the provider
- `final-score`: Final aggregated reputation score (0-100)

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `add-proof-type (proof-type (string-ascii 32))`
Adds a new valid proof type to the registry.

**Parameters**:
- `proof-type`: Name of the new proof type

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

#### `remove-proof-type (proof-type (string-ascii 32))`
Removes a proof type from the valid types registry.

**Parameters**:
- `proof-type`: Name of the proof type to remove

**Access**: Contract owner only

**Returns**: `(response bool uint)`

---

### Read-Only Functions

#### `get-oracle (oracle-address principal)`
Returns oracle information including active status, validations submitted, and registration block.

---

#### `is-active-oracle (oracle-address principal)`
Returns boolean indicating if the address is an active oracle.

---

#### `get-provider (provider-address principal)`
Returns provider information including name, reputation score, total validations, and timestamps.

---

#### `get-provider-score (provider-address principal)`
Returns the reputation score for a provider.

---

#### `get-proof-submission (provider-address principal) (oracle-address principal)`
Returns details of a specific proof submission by an oracle for a provider.

---

#### `get-validation-count (provider-address principal)`
Returns the number of validations received by a provider.

---

#### `is-valid-proof-type (proof-type (string-ascii 32))`
Returns boolean indicating if a proof type is valid.

---

#### `get-oracle-count`
Returns the total number of registered oracles.

---

#### `get-provider-count`
Returns the total number of registered providers.

---

#### `get-reputation-balance (account principal)`
Returns the reputation token balance for an account.

---

#### `get-contract-owner`
Returns the principal address of the contract owner.

## Deployment Guide

### Local Development (Devnet)

1. Run the Clarinet console:
```bash
cd VaultGuard_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet deployment generate --testnet
```

2. Update the generated deployment plan in `deployments/` directory with your testnet account.

3. Deploy to testnet:
```bash
clarinet deployment apply -p deployments/testnet-plan.yaml
```

4. Verify deployment on the [Stacks Explorer (Testnet)](https://explorer.stacks.co/?chain=testnet).

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

2. Ensure your deployment wallet has sufficient STX for transaction fees.

3. Review the deployment plan carefully:
```bash
cat deployments/mainnet-plan.yaml
```

4. Deploy to mainnet:
```bash
clarinet deployment apply -p deployments/mainnet-plan.yaml
```

5. Verify on [Stacks Explorer](https://explorer.stacks.co/).

### Post-Deployment Setup

After deployment, perform these initialization steps:

1. Call `initialize-proof-types` to set up default proof types
2. Register initial set of trusted oracles using `register-oracle`
3. Begin registering custody providers with `register-provider`

## Security Notes

### Access Control

- **Contract Owner**: The deploying address (`tx-sender` at deployment) has exclusive access to administrative functions including oracle registration, provider registration, reputation finalization, and proof type management. Consider implementing a multi-sig or DAO-based governance for production deployments.

### Oracle Trust Model

- The system relies on the honesty of registered oracles. Implement off-chain oracle reputation monitoring to identify and deactivate malicious oracles.
- Each oracle can only submit one proof per provider, preventing spam attacks.
- Minimum validation threshold (3) provides Byzantine fault tolerance against up to 1 malicious oracle out of 3.

### Data Integrity

- Proof hashes are stored on-chain but the actual proof documents should be stored on decentralized storage (IPFS, Arweave) with the hash serving as verification.
- All timestamps use `stacks-block-height` for immutable, verifiable timing.

### Token Economics

- Reputation tokens are minted, not pre-allocated, which means supply grows with network activity.
- Consider implementing token burning mechanisms or caps for production to manage inflation.

### Recommended Practices

1. **Audit**: Have the contract audited by a professional security firm before mainnet deployment.
2. **Upgradeability**: This contract is not upgradeable. Consider deploying behind a proxy pattern if upgrades are anticipated.
3. **Rate Limiting**: The contract does not implement rate limiting. Consider adding block-height-based cooldowns for sensitive operations.
4. **Key Management**: Secure the contract owner's private key with hardware wallets or multi-signature schemes.
5. **Monitoring**: Implement off-chain monitoring for contract events and suspicious activity patterns.

### Known Limitations

- No mechanism to remove or update a provider once registered
- Proof submissions cannot be updated or withdrawn
- Oracle validation history cannot be pruned
- No slashing mechanism for malicious oracles

## Testing

Run the contract tests using Clarinet:

```bash
cd VaultGuard_contract
clarinet test
```

For code coverage:

```bash
clarinet test --coverage
```

## License

MIT License

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit changes (`git commit -am 'Add new feature'`)
4. Push to branch (`git push origin feature/improvement`)
5. Open a Pull Request

## Support

For questions and support, please open an issue in the GitHub repository.
