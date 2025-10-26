# MetaBadge

A dynamic NFT badge system built on Stacks blockchain that evolves based on user achievements. MetaBadge issues NFT badges that track and visually evolve as users accumulate on-chain achievements such as staking time and DAO participation.

## Overview

MetaBadge is a Clarity smart contract that implements a unique dynamic NFT system where each badge automatically upgrades through different tiers (Bronze, Silver, Gold, Platinum, Diamond) as users increase their on-chain activity. The badge metadata and tier evolve in real-time based on a scoring system that combines staking duration and DAO voting participation.

## Features

- **Dynamic NFT Evolution**: Badges automatically evolve through five tiers based on achievement scores
- **Achievement Tracking**: Tracks staking time and DAO votes for each user
- **Tier-based System**: Progressive tiers from Bronze to Diamond with clear score thresholds
- **One Badge Per User**: Each user can mint only one badge, ensuring unique identity
- **Transferable Badges**: NFT badges can be transferred between users while preserving achievements
- **Real-time Updates**: Badge metadata updates automatically when achievements are recorded
- **Transparent Scoring**: Clear scoring formula combining staking time and DAO participation
- **On-chain Metadata**: All achievement data stored directly on the blockchain

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Token Standard**: NFT (SIP-009 compatible)
- **Network Support**: Mainnet, Testnet, Devnet

### Badge Tier System

The badge tier is determined by the total achievement score:

| Tier | Score Threshold | Description |
|------|----------------|-------------|
| Bronze | 100 | Entry-level tier for new participants |
| Silver | 500 | Active community member |
| Gold | 1,000 | Dedicated contributor |
| Platinum | 5,000 | Elite community member |
| Diamond | 10,000 | Top-tier achievement |

### Scoring Formula

```
Total Score = Staking Time + (DAO Votes × 10)
```

- Staking time contributes 1 point per unit
- Each DAO vote contributes 10 points to emphasize governance participation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for additional tooling)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MetaBadge
```

2. Navigate to the contract directory:
```bash
cd MetaBadge_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting a Badge

When a user first joins the system, they can mint a badge. The badge will be assigned an initial tier based on any existing tracked achievements:

```clarity
;; Mint a new badge for a user
(contract-call? .MetaBadge mint-badge tx-sender)
```

### Updating Staking Time

Record additional staking time for the badge owner. This automatically recalculates the score and updates the tier if thresholds are crossed:

```clarity
;; Add 150 units of staking time
(contract-call? .MetaBadge update-staking-time u150)
```

### Recording DAO Votes

Track DAO participation by recording votes. Each vote has a 10x multiplier in the scoring system:

```clarity
;; Add 5 DAO votes
(contract-call? .MetaBadge update-dao-votes u5)
```

### Transferring a Badge

Badges can be transferred to other users, preserving all achievement data:

```clarity
;; Transfer badge ID 1 from current owner to new recipient
(contract-call? .MetaBadge transfer u1 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Querying Badge Information

Check badge achievements and tier:

```clarity
;; Get achievements for badge ID 1
(contract-call? .MetaBadge get-badge-achievements u1)

;; Get badge tier
(contract-call? .MetaBadge get-badge-tier u1)

;; Get user's badge ID
(contract-call? .MetaBadge get-user-badge-id 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get user statistics
(contract-call? .MetaBadge get-user-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### `mint-badge`
```clarity
(define-public (mint-badge (recipient principal)) (response uint uint))
```
Mints a new badge NFT for the specified recipient. Each user can only mint one badge.

**Parameters:**
- `recipient`: Principal address to receive the badge

**Returns:**
- Success: Token ID of the minted badge
- Error: `err-already-minted` (u103) if user already has a badge

#### `update-staking-time`
```clarity
(define-public (update-staking-time (additional-time uint)) (response bool uint))
```
Records additional staking time for the caller and updates their badge tier accordingly.

**Parameters:**
- `additional-time`: Amount of staking time to add

**Returns:**
- Success: `true`
- Error: `err-token-not-found` (u102) if caller has no badge

#### `update-dao-votes`
```clarity
(define-public (update-dao-votes (additional-votes uint)) (response bool uint))
```
Records additional DAO votes for the caller and updates their badge tier accordingly.

**Parameters:**
- `additional-votes`: Number of votes to add

**Returns:**
- Success: `true`
- Error: `err-token-not-found` (u102) if caller has no badge

#### `transfer`
```clarity
(define-public (transfer (token-id uint) (sender principal) (recipient principal)) (response bool uint))
```
Transfers a badge from one user to another. Updates ownership mappings while preserving achievement data.

**Parameters:**
- `token-id`: ID of the badge to transfer
- `sender`: Current owner (must be tx-sender)
- `recipient`: New owner address

**Returns:**
- Success: `true`
- Error: `err-not-token-owner` (u101) if sender is not the caller

#### `set-base-token-uri`
```clarity
(define-public (set-base-token-uri (new-uri (string-ascii 256))) (response bool uint))
```
Administrative function to update the base URI for token metadata. Only callable by contract owner.

**Parameters:**
- `new-uri`: New base URI string

**Returns:**
- Success: `true`
- Error: `err-owner-only` (u100) if caller is not contract owner

### Read-Only Functions

#### `get-last-token-id`
Returns the most recently minted token ID.

#### `get-token-uri`
Returns the metadata URI for a specific token ID.

#### `get-owner`
Returns the owner of a specific token ID.

#### `get-badge-achievements`
Returns the achievement data for a specific badge, including staking time, DAO votes, total score, tier, and mint block height.

#### `get-user-badge-id`
Returns the badge ID owned by a specific user.

#### `get-user-stats`
Returns cumulative statistics for a user including total staking time, total DAO votes, and last update block height.

#### `get-badge-tier`
Returns the current tier of a specific badge.

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation restricted to contract owner |
| u101 | `err-not-token-owner` | Caller is not the token owner |
| u102 | `err-token-not-found` | Token does not exist |
| u103 | `err-already-minted` | User already has a badge |
| u104 | `err-invalid-achievement` | Invalid achievement value |

## Deployment Guide

### Deploy to Devnet

1. Start Clarinet console in devnet mode:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .MetaBadge mint-badge tx-sender)
```

### Deploy to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Deploy to Mainnet

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Ensure you have sufficient STX for deployment fees

4. Deploy using Clarinet:
```bash
clarinet deployments apply --network mainnet
```

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set the base token URI to point to your metadata API:
```clarity
(contract-call? .MetaBadge set-base-token-uri "https://api.metabadge.io/metadata/")
```

2. Verify the contract is functioning correctly by minting a test badge

3. Set up off-chain infrastructure to serve dynamic metadata based on badge tiers

## Security Notes

### Audit Recommendations

- **Third-Party Audit**: Recommended before mainnet deployment, especially for high-value applications
- **Access Controls**: Contract owner privileges limited to URI updates only
- **State Validation**: All state changes include appropriate assertions and error handling

### Security Features

1. **Single Badge Per User**: The `err-already-minted` check prevents users from minting multiple badges, ensuring unique identity

2. **Owner Verification**: Transfer function validates that `tx-sender` matches the `sender` parameter, preventing unauthorized transfers

3. **Safe Integer Operations**: All arithmetic operations use Clarity's built-in overflow protection

4. **Immutable Achievements**: Achievement history is preserved during transfers, preventing data manipulation

5. **No External Dependencies**: Contract is self-contained with no external contract calls that could introduce vulnerabilities

### Known Limitations

1. **No Badge Burning**: Current implementation does not include a burn function. Badges persist indefinitely once minted

2. **Simplified uint-to-ascii**: The helper function for converting token IDs to strings is simplified and may not work correctly for IDs greater than 9. Consider implementing a full conversion function for production use

3. **Achievement Source Trust**: The contract trusts callers to accurately report staking time and DAO votes. In production, integrate with verified data sources or oracle systems

4. **URI Update Authority**: Contract owner can update the base URI at any time, potentially affecting all token metadata

### Best Practices for Integration

1. **Achievement Verification**: Implement off-chain verification or oracle integration to validate achievement data before calling update functions

2. **Metadata Consistency**: Ensure your metadata API returns tier-appropriate visuals and attributes matching on-chain tier data

3. **Rate Limiting**: Consider implementing cooldown periods for achievement updates to prevent spam

4. **Event Monitoring**: Monitor contract events to track badge evolution and user activity

5. **Backup Ownership Data**: Maintain off-chain records of badge ownership and achievements for redundancy

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description of changes

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review documentation in the `/docs` folder (if available)

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and composability of Bitcoin settlement.
