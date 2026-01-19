# CareTrace

Tokenizes medical device certification data as NFTs, enabling rapid, auditable recall management via smart contracts on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

CareTrace is a Clarity smart contract system designed to modernize medical device certification and recall management. By tokenizing device certifications as NFTs on the Stacks blockchain, CareTrace provides an immutable, transparent, and auditable record of device lifecycles from certification through potential recalls.

The system addresses critical challenges in the medical device industry:

- **Traceability**: Complete chain of custody for device certifications
- **Rapid Recall Response**: Immediate status updates propagated across the network
- **Regulatory Compliance**: Immutable audit trails for regulatory inspections
- **Transparency**: Public verification of device certification status

## Features

### NFT-Based Device Certification
- Each medical device certification is minted as a unique non-fungible token
- Certifications include manufacturer details, model/serial numbers, certification dates, and regulatory body information
- Support for three FDA device classes (Class I, II, III)
- Off-chain metadata linking via IPFS hash storage

### Comprehensive Recall Management
- Three-tier recall classification system aligned with FDA standards:
  - **Class I**: Most severe - reasonable probability of serious health consequences
  - **Class II**: May cause temporary health problems
  - **Class III**: Not likely to cause adverse health consequences
- Full recall lifecycle tracking from initiation to resolution
- Active recall counter for system-wide monitoring

### Role-Based Access Control
- Contract owner administration
- Authorized certifier registry for certification bodies
- Registered manufacturer management
- Granular permission controls for different operations

### Complete Audit Trail
- Automatic logging of all certification events
- Timestamped entries with actor identification
- Action categorization and detailed descriptions
- Per-device audit log indexing

### Certification Lifecycle Management
- Active, Recalled, Suspended, and Expired status tracking
- Certification suspension and reinstatement
- Expiration date management and renewal
- Metadata updates for documentation changes

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| NFT Standard | SIP-009 Compatible |
| License | MIT |

### Data Structures

**Device Certification Record:**
```
{
    manufacturer: principal,
    device-name: (string-ascii 100),
    model-number: (string-ascii 50),
    serial-number: (string-ascii 50),
    certification-date: uint,
    expiration-date: uint,
    certification-body: (string-ascii 100),
    device-class: uint,
    status: uint,
    metadata-hash: (buff 32)
}
```

**Recall Record:**
```
{
    recall-date: uint,
    recall-class: uint,
    reason: (string-ascii 200),
    initiated-by: principal,
    affected-units: uint,
    resolution-status: bool
}
```

### Status Codes

| Status | Code | Description |
|--------|------|-------------|
| Active | 1 | Certification is valid and in good standing |
| Recalled | 2 | Device has been recalled |
| Suspended | 3 | Certification temporarily suspended |
| Expired | 4 | Certification has expired |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks permission for operation |
| ERR-DEVICE-NOT-FOUND | u101 | Device ID does not exist |
| ERR-DEVICE-ALREADY-EXISTS | u102 | Device already registered |
| ERR-INVALID-STATUS | u103 | Invalid status transition |
| ERR-ALREADY-RECALLED | u104 | Device already in recall status |
| ERR-NOT-RECALLED | u105 | Device not in recall status |
| ERR-INVALID-INPUT | u106 | Invalid input parameters |
| ERR-TRANSFER-FAILED | u107 | NFT transfer failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16.0.0 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CareTrace.git
cd CareTrace
```

2. Install dependencies:
```bash
cd CareTrace_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Or using Vitest:
```bash
npm test
```

## Usage Examples

### Registering a Manufacturer

```clarity
;; Contract owner registers a new manufacturer
(contract-call? .CareTrace register-manufacturer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Authorizing a Certifier

```clarity
;; Contract owner authorizes a certification body
(contract-call? .CareTrace authorize-certifier 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Minting a Device Certification

```clarity
;; Manufacturer or certifier mints a new device certification
(contract-call? .CareTrace mint-device-certification
    "CardioMonitor Pro"           ;; device-name
    "CM-2024-X1"                  ;; model-number
    "SN-001234567"                ;; serial-number
    u52560                        ;; expiration-date (block height)
    "FDA Center for Devices"      ;; certification-body
    u2                            ;; device-class (Class II)
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; metadata-hash
)
```

### Initiating a Recall

```clarity
;; Initiate a Class II recall
(contract-call? .CareTrace initiate-recall
    u1                            ;; device-id
    u2                            ;; recall-class (Class II)
    "Battery overheating issue detected in specific lot numbers"  ;; reason
    u5000                         ;; affected-units
)
```

### Resolving a Recall

```clarity
;; Resolve a recall after corrective action
(contract-call? .CareTrace resolve-recall
    u1                            ;; device-id
    "Battery replacement program completed for all affected units"  ;; resolution-details
)
```

### Querying Device Status

```clarity
;; Check if a device certification is active
(contract-call? .CareTrace is-certification-active u1)

;; Get full certification details
(contract-call? .CareTrace get-device-certification u1)

;; Verify certification validity
(contract-call? .CareTrace verify-certification u1)
```

### Transferring Certification Ownership

```clarity
;; Transfer device certification to new owner
(contract-call? .CareTrace transfer-certification
    u1                            ;; device-id
    'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDTV2T5T8BSXAD  ;; recipient
)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `transfer-ownership` | Owner | Transfer contract ownership to new principal |
| `register-manufacturer` | Owner | Add a principal to the manufacturer registry |
| `remove-manufacturer` | Owner | Remove a principal from the manufacturer registry |
| `authorize-certifier` | Owner | Grant certification authority to a principal |
| `revoke-certifier` | Owner | Remove certification authority from a principal |

### Certification Functions

| Function | Access | Description |
|----------|--------|-------------|
| `mint-device-certification` | Manufacturer/Certifier/Owner | Create new device certification NFT |
| `transfer-certification` | NFT Owner | Transfer certification to another principal |
| `suspend-certification` | Certifier/Owner | Temporarily suspend a certification |
| `reinstate-certification` | Certifier/Owner | Restore a suspended certification |
| `renew-certification` | Certifier/Owner | Update certification expiration date |
| `update-metadata` | Manufacturer/Owner | Update off-chain metadata reference |

### Recall Functions

| Function | Access | Description |
|----------|--------|-------------|
| `initiate-recall` | Manufacturer/Certifier/Owner | Start recall process for a device |
| `resolve-recall` | Initiator/Manufacturer/Owner | Mark recall as resolved |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-contract-owner` | Returns current contract owner |
| `get-device-certification` | Returns full certification data for device |
| `get-recall-info` | Returns recall details for device |
| `get-device-owner` | Returns NFT owner for device |
| `is-device-recalled` | Checks if device is in recall status |
| `is-certification-active` | Checks if certification is active |
| `get-device-status` | Returns current status code for device |
| `get-total-devices` | Returns total registered devices count |
| `get-active-recalls-count` | Returns count of active recalls |
| `get-next-device-id` | Returns next available device ID |
| `is-certifier` | Checks if principal is authorized certifier |
| `is-manufacturer` | Checks if principal is registered manufacturer |
| `get-audit-log` | Returns specific audit log entry |
| `get-audit-log-count` | Returns total audit entries for device |
| `verify-certification` | Returns comprehensive validity check |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Stacks network:
```bash
cd CareTrace_contract
clarinet devnet start
```

2. Deploy contracts in the Clarinet console:
```bash
clarinet console
```

3. The contract will be available at the deployer address specified in `Clarinet.toml`.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
stacks_node_rpc_address = "https://stacks-node-api.testnet.stacks.co"

[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`:
```toml
[network]
name = "mainnet"
stacks_node_rpc_address = "https://stacks-node-api.stacks.co"

[accounts.deployer]
mnemonic = "<your-mainnet-mnemonic>"
```

2. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply deployment (requires STX for transaction fees):
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deploying the contract:

1. **Register Initial Manufacturers:**
```clarity
(contract-call? .CareTrace register-manufacturer '<manufacturer-principal>)
```

2. **Authorize Certification Bodies:**
```clarity
(contract-call? .CareTrace authorize-certifier '<certifier-principal>)
```

3. **Verify Contract State:**
```clarity
(contract-call? .CareTrace get-contract-owner)
(contract-call? .CareTrace get-total-devices)
```

## Security Notes

### Access Control

- The contract implements role-based access control with three tiers: Owner, Certifiers, and Manufacturers
- Only the contract owner can manage the registries for manufacturers and certifiers
- Certification minting requires registration as a manufacturer, authorization as a certifier, or owner status
- Recall initiation is restricted to the device manufacturer, authorized certifiers, or the contract owner

### Audit Trail Integrity

- All state-changing operations are logged to the immutable audit trail
- Audit logs include block height timestamps, actor principals, and action details
- Logs cannot be modified or deleted after creation

### Status Transition Safeguards

- Devices cannot be suspended if already recalled
- Recalls can only be resolved for devices in recalled status
- Reinstatement is only possible for suspended devices

### Recommended Practices

1. **Key Management**: Secure the contract owner private key using hardware wallets or multi-signature arrangements
2. **Certifier Vetting**: Implement off-chain verification before authorizing certifiers
3. **Metadata Validation**: Verify IPFS hashes before updating metadata references
4. **Regular Audits**: Periodically review audit logs for unauthorized access attempts
5. **Expiration Monitoring**: Implement off-chain monitoring for certification expirations

### Known Limitations

- The contract does not implement time-based expiration checks automatically; off-chain monitoring is required
- Audit log retrieval requires iterating through individual log indices
- Maximum string lengths are enforced at the contract level (device-name: 100, model-number: 50, serial-number: 50, reason: 200 characters)

### Upgradeability

This contract is not upgradeable once deployed. For future enhancements:

- Deploy a new contract version
- Implement a migration strategy for existing certifications
- Consider using a proxy pattern for future deployments if upgradeability is required

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the project repository.
