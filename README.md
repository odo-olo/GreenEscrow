# GreenEscrow

A Clarity smart contract for holding carbon credits in escrow with milestone-based releases on the Stacks blockchain.

## Overview

GreenEscrow is a decentralized escrow system designed specifically for carbon credit transactions. The contract enables secure, milestone-based releases of carbon credits between buyers and sellers, ensuring project milestones are met before credits are released. The system includes built-in dispute resolution mechanisms to handle conflicts between parties.

## Features

- **Milestone-Based Releases**: Break down carbon credit transfers into multiple milestones for gradual project progress tracking
- **Secure Escrow Management**: Carbon credits are held securely until milestone completion is verified
- **Buyer-Seller Protection**: Both parties have clearly defined roles and permissions
- **Dispute Resolution**: Built-in dispute mechanism with contract owner arbitration
- **Progress Tracking**: Real-time visibility into escrow progress and released credits
- **Flexible Configuration**: Support for multiple milestones per escrow with custom descriptions and credit allocations
- **Escrow Cancellation**: Buyers can cancel escrows if no credits have been released
- **Transparent State**: All escrow, milestone, and dispute data is readable on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Name**: GreenEscrow
- **Version**: 1.0.0
- **Epoch**: Latest

### Contract Architecture

The contract utilizes the following data structures:

**Data Maps:**
- `escrows`: Stores escrow details including buyer, seller, total credits, released credits, and status
- `milestones`: Tracks individual milestone information for each escrow
- `escrow-milestone-count`: Maintains the total number of milestones per escrow
- `disputes`: Records dispute information and resolution status

**Data Variables:**
- `escrow-id-nonce`: Auto-incrementing counter for unique escrow IDs

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-unauthorized | Caller lacks permission for this action |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-amount | Invalid credit amount specified |
| u105 | err-insufficient-balance | Insufficient balance for operation |
| u106 | err-milestone-not-completed | Milestone not yet completed |
| u107 | err-already-released | Credits already released |
| u108 | err-escrow-locked | Escrow is locked (inactive) |
| u109 | err-invalid-milestone | Invalid milestone ID |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Basic understanding of Clarity and Stacks blockchain
- Node.js and npm (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GreenEscrow
```

2. Navigate to the contract directory:
```bash
cd GreenEscrow_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Escrow

As a buyer, create a new escrow with a seller and total credit amount:

```clarity
(contract-call? .GreenEscrow create-escrow
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; seller principal
  u1000                                        ;; total credits
  u3)                                          ;; number of milestones
```

This returns an escrow ID (e.g., `u0`) for future reference.

### Adding Milestones

After creating an escrow, the buyer adds milestone details:

```clarity
;; Add first milestone
(contract-call? .GreenEscrow add-milestone
  u0                                           ;; escrow-id
  u0                                           ;; milestone-id
  "Tree planting phase completed"              ;; description
  u300)                                        ;; credits for this milestone

;; Add second milestone
(contract-call? .GreenEscrow add-milestone
  u0
  u1
  "Forest verification completed"
  u400)

;; Add third milestone
(contract-call? .GreenEscrow add-milestone
  u0
  u2
  "Carbon sequestration validated"
  u300)
```

### Depositing Credits

The buyer deposits credits into the escrow:

```clarity
(contract-call? .GreenEscrow deposit-credits
  u0                                           ;; escrow-id
  u1000)                                       ;; amount
```

Note: In the current implementation, this function tracks deposits symbolically. For production use, integrate with SIP-010 fungible token standard.

### Completing a Milestone

The seller marks a milestone as completed:

```clarity
(contract-call? .GreenEscrow complete-milestone
  u0                                           ;; escrow-id
  u0)                                          ;; milestone-id
```

### Releasing Credits

After verifying milestone completion, the buyer releases credits:

```clarity
(contract-call? .GreenEscrow release-milestone-credits
  u0                                           ;; escrow-id
  u0)                                          ;; milestone-id
```

### Raising a Dispute

Either party can raise a dispute:

```clarity
(contract-call? .GreenEscrow raise-dispute
  u0                                           ;; escrow-id
  "Milestone verification failed")             ;; reason
```

This automatically locks the escrow, preventing further milestone releases.

### Resolving a Dispute

The contract owner resolves disputes:

```clarity
(contract-call? .GreenEscrow resolve-dispute
  u0                                           ;; escrow-id
  true)                                        ;; activate-escrow (true/false)
```

### Cancelling an Escrow

The buyer can cancel an escrow if no credits have been released:

```clarity
(contract-call? .GreenEscrow cancel-escrow
  u0)                                          ;; escrow-id
```

### Querying Escrow Information

Read-only functions for data retrieval:

```clarity
;; Get escrow details
(contract-call? .GreenEscrow get-escrow u0)

;; Get milestone details
(contract-call? .GreenEscrow get-milestone u0 u0)

;; Get milestone count
(contract-call? .GreenEscrow get-milestone-count u0)

;; Get dispute details
(contract-call? .GreenEscrow get-dispute u0)

;; Check if milestone is completed
(contract-call? .GreenEscrow is-milestone-completed u0 u0)

;; Check if milestone credits are released
(contract-call? .GreenEscrow is-milestone-released u0 u0)

;; Get escrow progress
(contract-call? .GreenEscrow get-escrow-progress u0)

;; Get current escrow ID nonce
(contract-call? .GreenEscrow get-current-escrow-id)
```

## Contract Functions Documentation

### Public Functions

#### create-escrow
```clarity
(define-public (create-escrow (seller principal) (total-credits uint) (milestone-count uint)))
```
Creates a new escrow agreement between buyer (caller) and seller.

**Parameters:**
- `seller`: Principal address of the seller
- `total-credits`: Total carbon credits to be held in escrow
- `milestone-count`: Number of milestones for this escrow

**Returns:** `(ok escrow-id)` on success

**Access:** Any principal (becomes the buyer)

#### add-milestone
```clarity
(define-public (add-milestone (escrow-id uint) (milestone-id uint) (description (string-ascii 256)) (credits-amount uint)))
```
Adds milestone details to an existing escrow.

**Parameters:**
- `escrow-id`: ID of the escrow
- `milestone-id`: Milestone number (0-indexed, must be less than milestone-count)
- `description`: Description of the milestone (max 256 characters)
- `credits-amount`: Number of credits to release upon milestone completion

**Returns:** `(ok true)` on success

**Access:** Buyer only

#### deposit-credits
```clarity
(define-public (deposit-credits (escrow-id uint) (amount uint)))
```
Deposits carbon credits into the escrow.

**Parameters:**
- `escrow-id`: ID of the escrow
- `amount`: Number of credits to deposit

**Returns:** `(ok true)` on success

**Access:** Buyer only

**Note:** Current implementation is symbolic. Production version should integrate with SIP-010 token transfers.

#### complete-milestone
```clarity
(define-public (complete-milestone (escrow-id uint) (milestone-id uint)))
```
Marks a milestone as completed.

**Parameters:**
- `escrow-id`: ID of the escrow
- `milestone-id`: ID of the milestone to mark as completed

**Returns:** `(ok true)` on success

**Access:** Seller only

#### release-milestone-credits
```clarity
(define-public (release-milestone-credits (escrow-id uint) (milestone-id uint)))
```
Releases credits for a completed milestone to the seller.

**Parameters:**
- `escrow-id`: ID of the escrow
- `milestone-id`: ID of the milestone to release

**Returns:** `(ok true)` on success

**Access:** Buyer only

**Requirements:** Milestone must be marked as completed

#### raise-dispute
```clarity
(define-public (raise-dispute (escrow-id uint) (reason (string-ascii 512))))
```
Raises a dispute on an escrow, automatically locking it.

**Parameters:**
- `escrow-id`: ID of the escrow
- `reason`: Reason for the dispute (max 512 characters)

**Returns:** `(ok true)` on success

**Access:** Buyer or Seller

**Side Effect:** Locks the escrow (sets is-active to false)

#### resolve-dispute
```clarity
(define-public (resolve-dispute (escrow-id uint) (activate-escrow bool)))
```
Resolves an existing dispute.

**Parameters:**
- `escrow-id`: ID of the escrow
- `activate-escrow`: Whether to reactivate the escrow after resolution

**Returns:** `(ok true)` on success

**Access:** Contract owner only

#### cancel-escrow
```clarity
(define-public (cancel-escrow (escrow-id uint)))
```
Cancels an escrow if no credits have been released.

**Parameters:**
- `escrow-id`: ID of the escrow to cancel

**Returns:** `(ok true)` on success

**Access:** Buyer only

**Requirements:** No credits must have been released

### Read-Only Functions

#### get-escrow
```clarity
(define-read-only (get-escrow (escrow-id uint)))
```
Returns complete escrow details.

**Returns:** Optional tuple with escrow data or none

#### get-milestone
```clarity
(define-read-only (get-milestone (escrow-id uint) (milestone-id uint)))
```
Returns milestone details.

**Returns:** Optional tuple with milestone data or none

#### get-milestone-count
```clarity
(define-read-only (get-milestone-count (escrow-id uint)))
```
Returns the total number of milestones for an escrow.

**Returns:** Optional tuple containing count or none

#### get-dispute
```clarity
(define-read-only (get-dispute (escrow-id uint)))
```
Returns dispute details for an escrow.

**Returns:** Optional tuple with dispute data or none

#### is-milestone-completed
```clarity
(define-read-only (is-milestone-completed (escrow-id uint) (milestone-id uint)))
```
Checks if a milestone is marked as completed.

**Returns:** `(ok bool)` or error

#### is-milestone-released
```clarity
(define-read-only (is-milestone-released (escrow-id uint) (milestone-id uint)))
```
Checks if milestone credits have been released.

**Returns:** `(ok bool)` or error

#### get-escrow-progress
```clarity
(define-read-only (get-escrow-progress (escrow-id uint)))
```
Returns progress statistics for an escrow.

**Returns:** `(ok tuple)` containing total-credits, released-credits, and progress-percentage

#### get-current-escrow-id
```clarity
(define-read-only (get-current-escrow-id))
```
Returns the current escrow ID nonce.

**Returns:** `(ok uint)` with the next escrow ID to be assigned

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .GreenEscrow get-current-escrow-id)
```

3. Test contract functions using the console or test files.

### Testnet Deployment

1. Update `settings/Testnet.toml` with your deployment configuration.

2. Generate a deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

4. Verify deployment:
```bash
clarinet deployment check --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration.

2. Thoroughly audit the contract code and test all scenarios.

3. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

4. Review the deployment plan carefully.

5. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

6. Verify the deployment and monitor initial transactions.

### Post-Deployment

- Record the deployed contract address
- Update frontend applications with the contract address
- Monitor contract interactions and events
- Maintain the contract owner private key securely

## Security Notes

### Current Limitations

1. **Token Integration**: The current `deposit-credits` function is symbolic and does not actually transfer tokens. For production use, integrate with SIP-010 fungible token standard to handle actual carbon credit tokens.

2. **Milestone Credit Validation**: The contract does not automatically validate that the sum of milestone credits equals the total escrow credits. Buyers should ensure accurate milestone allocations.

3. **Owner Centralization**: Dispute resolution relies on a single contract owner. Consider implementing multi-signature or DAO-based governance for production environments.

### Security Best Practices

1. **Input Validation**: The contract validates inputs (non-zero amounts, valid milestone IDs), but always verify data on the frontend as well.

2. **Access Control**: Functions enforce strict access control using assertions. Only authorized parties can execute sensitive operations.

3. **State Consistency**: The contract maintains state consistency by checking conditions before state modifications.

4. **Reentrancy Protection**: Clarity's design prevents reentrancy attacks by default.

5. **Integer Overflow**: Clarity uses safe arithmetic operations that prevent integer overflow.

### Audit Recommendations

Before production deployment:

1. **Third-Party Audit**: Engage professional auditors to review the contract code
2. **Formal Verification**: Apply formal verification techniques to critical functions
3. **Testnet Testing**: Conduct extensive testing on testnet with real-world scenarios
4. **Bug Bounty**: Consider establishing a bug bounty program
5. **Gradual Rollout**: Start with limited amounts and gradually increase as confidence grows

### Operational Security

1. **Private Key Management**: Secure the contract owner private key using hardware wallets or secure key management systems
2. **Monitoring**: Implement monitoring for unusual contract activity
3. **Upgrade Path**: Plan for potential contract upgrades or migrations
4. **Emergency Procedures**: Establish procedures for handling security incidents
5. **Documentation**: Maintain comprehensive documentation of all contract interactions

## License

This project is provided as-is for educational and development purposes. Please ensure compliance with applicable regulations when dealing with carbon credits and financial instruments.

## Support and Contributions

For questions, issues, or contributions, please refer to the project repository.

---

**Disclaimer**: This smart contract is provided as-is without warranties. Users should conduct thorough testing and auditing before using in production environments, especially when handling real carbon credits or financial instruments.
