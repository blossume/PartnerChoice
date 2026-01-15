# PartnerChoice

Blockchain platform enabling takeover bid coordination and strategic partnership approvals through time-locked voting and competing proposal mechanisms.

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

PartnerChoice is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It provides a transparent and secure mechanism for organizations to coordinate takeover bids and approve strategic partnerships through stake-weighted voting.

The platform implements time-locked voting periods, quorum requirements, and support for competing proposals (counter-offers), ensuring fair and democratic decision-making processes.

## Features

### Stake-Based Voting
- Users stake STX tokens to gain voting power
- Voting weight is proportional to staked amount
- Minimum lock period of 72 blocks (~12 hours) ensures commitment
- Tokens can be unstaked after the lock period expires

### Proposal Types
- **Takeover Bids**: Coordinate acquisition proposals with target entity specification
- **Strategic Partnerships**: Approve partnership agreements with defined terms

### Competing Proposals
- Counter-offers can be submitted within a 288-block window (~2 days)
- Competing proposals must offer higher amounts than the parent proposal
- Competing proposals share the same voting end time as the parent

### Time-Locked Voting
- Configurable voting periods between 144 blocks (~1 day) and 4320 blocks (~30 days)
- Built-in lock period after voting ends to prevent manipulation
- Clear voting windows with on-chain deadline tracking

### Quorum and Approval Thresholds
- 30% quorum requirement (total votes / total staked)
- Greater than 50% approval threshold for passing proposals
- Transparent vote counting with basis points precision

### Proposal Lifecycle Management
- Active, Approved, Rejected, Cancelled, and Superseded statuses
- Finalization mechanism to lock in results after voting
- Cancellation support for creators and contract owner

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin layer-2 blockchain |
| Language | Clarity 3 | Non-Turing complete smart contract language |
| Min Voting Period | 144 blocks | Approximately 1 day |
| Max Voting Period | 4320 blocks | Approximately 30 days |
| Min Lock Period | 72 blocks | Approximately 12 hours |
| Competing Window | 288 blocks | Approximately 2 days |
| Quorum Threshold | 30% | 3000 basis points |
| Approval Threshold | >50% | 5001 basis points |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Proposal voting period has ended |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in active status |
| u104 | ERR-ALREADY-VOTED | User has already voted on this proposal |
| u105 | ERR-VOTING-NOT-ENDED | Voting period has not concluded |
| u106 | ERR-VOTING-ENDED | Voting period has already ended |
| u107 | ERR-INVALID-AMOUNT | Invalid amount or parameter value |
| u108 | ERR-INSUFFICIENT-STAKE | User lacks required stake for action |
| u109 | ERR-LOCK-NOT-EXPIRED | Token lock period has not expired |
| u110 | ERR-NO-STAKE-FOUND | User has no staked tokens |
| u111 | ERR-PROPOSAL-ALREADY-FINALIZED | Proposal has already been finalized |
| u112 | ERR-COMPETING-PROPOSAL-EXISTS | Cannot create competing proposal for competing proposal |
| u113 | ERR-INVALID-TITLE | Proposal title is empty |
| u114 | ERR-INVALID-DESCRIPTION | Proposal description is empty |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/PartnerChoice.git
cd PartnerChoice
```

2. Navigate to the contract directory:
```bash
cd PartnerChoice_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run the test suite:
```bash
clarinet test
```

5. Start a local development console:
```bash
clarinet console
```

## Usage Examples

### Staking Tokens

Stake STX tokens to gain voting power:

```clarity
;; Stake 1000 STX for 144 blocks (~1 day)
(contract-call? .PartnerChoice stake-tokens u1000000000 u144)

;; Stake additional tokens with longer lock period
(contract-call? .PartnerChoice stake-tokens u500000000 u288)
```

### Creating a Proposal

Create a takeover bid proposal:

```clarity
;; Create a takeover proposal
(contract-call? .PartnerChoice create-proposal
  "Acquisition of Target Corp"
  "Strategic acquisition to expand market presence and integrate complementary technologies"
  u1  ;; PROPOSAL-TYPE-TAKEOVER
  (some 'SP2TARGET...)  ;; target entity address
  u10000000000  ;; offer amount in micro-STX
  u1440  ;; voting period (~10 days)
)
```

Create a partnership proposal:

```clarity
;; Create a partnership proposal
(contract-call? .PartnerChoice create-proposal
  "Strategic Partnership with Tech Inc"
  "Joint venture for product development and market expansion"
  u2  ;; PROPOSAL-TYPE-PARTNERSHIP
  (some 'SP2PARTNER...)  ;; partner entity address
  u5000000000  ;; partnership investment amount
  u720  ;; voting period (~5 days)
)
```

### Creating a Competing Proposal

Submit a counter-offer to an existing proposal:

```clarity
;; Create a competing proposal with higher offer
(contract-call? .PartnerChoice create-competing-proposal
  u1  ;; parent proposal ID
  "Enhanced Acquisition Offer"
  "Improved terms with additional synergy benefits and employee retention guarantees"
  u12000000000  ;; higher offer amount
)
```

### Voting on Proposals

Cast votes on active proposals:

```clarity
;; Vote in favor of proposal 1
(contract-call? .PartnerChoice vote u1 true)

;; Vote against proposal 2
(contract-call? .PartnerChoice vote u2 false)
```

### Finalizing a Proposal

Finalize a proposal after voting ends:

```clarity
;; Finalize proposal after voting period
(contract-call? .PartnerChoice finalize-proposal u1)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .PartnerChoice get-proposal u1)

;; Check if voting is still open
(contract-call? .PartnerChoice is-voting-open u1)

;; Get remaining voting time
(contract-call? .PartnerChoice get-voting-time-remaining u1)

;; Get current approval percentage
(contract-call? .PartnerChoice get-approval-percentage u1)

;; Check quorum status
(contract-call? .PartnerChoice check-quorum-status u1)
```

### Managing Stakes

```clarity
;; Get user stake information
(contract-call? .PartnerChoice get-user-stake 'SP2USER...)

;; Get voting power
(contract-call? .PartnerChoice get-voting-power 'SP2USER...)

;; Unstake tokens after lock period
(contract-call? .PartnerChoice unstake-tokens u500000000)
```

## Contract Functions

### Public Functions

#### stake-tokens
```clarity
(stake-tokens (amount uint) (lock-blocks uint)) -> (response {staked: uint, locked-until: uint} uint)
```
Stake STX tokens to gain voting power. Tokens are locked for the specified number of blocks.

#### unstake-tokens
```clarity
(unstake-tokens (amount uint)) -> (response uint uint)
```
Withdraw staked tokens after the lock period has expired.

#### create-proposal
```clarity
(create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-type uint)
  (target-entity (optional principal))
  (offer-amount uint)
  (voting-period uint)) -> (response uint uint)
```
Create a new takeover bid or partnership proposal. Requires staked tokens.

#### create-competing-proposal
```clarity
(create-competing-proposal
  (parent-proposal-id uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
  (offer-amount uint)) -> (response uint uint)
```
Create a counter-offer to an existing proposal with a higher offer amount.

#### vote
```clarity
(vote (proposal-id uint) (vote-for bool)) -> (response {proposal-id: uint, vote: bool, weight: uint} uint)
```
Cast a stake-weighted vote on an active proposal.

#### finalize-proposal
```clarity
(finalize-proposal (proposal-id uint)) -> (response {proposal-id: uint, status: uint, quorum-met: bool, votes-for: uint, votes-against: uint} uint)
```
Finalize a proposal after the voting period ends, determining approval or rejection.

#### cancel-proposal
```clarity
(cancel-proposal (proposal-id uint)) -> (response uint uint)
```
Cancel an active proposal. Only callable by the proposal creator or contract owner.

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-proposal` | Proposal data | Get complete proposal details |
| `get-vote` | Vote record | Get a user's vote on a proposal |
| `get-user-stake` | Stake data | Get user's stake information |
| `get-voting-power` | uint | Get user's current voting weight |
| `get-total-staked` | uint | Get total staked amount in contract |
| `get-proposal-count` | uint | Get total number of proposals |
| `has-voted` | bool | Check if user has voted on proposal |
| `get-proposal-status` | uint | Get current proposal status |
| `is-voting-open` | bool | Check if voting is currently active |
| `get-voting-time-remaining` | uint | Get blocks until voting ends |
| `is-competing-proposal` | bool | Check if proposal is a counter-offer |
| `get-competing-count` | uint | Get number of competing proposals |
| `get-approval-percentage` | uint | Get current approval rate (basis points) |
| `check-quorum-status` | bool | Check if quorum is currently met |

## Deployment Guide

### Local Development (Devnet)

1. Start a local Devnet:
```bash
clarinet devnet start
```

2. Deploy the contract:
```bash
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX in your deployer wallet

3. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Apply deployment (requires confirmation):
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

After deployment, verify the contract:

```bash
# Check contract is deployed
stx get_contract_interface <deployer-address> PartnerChoice

# Verify initial state
clarinet console
> (contract-call? '<deployer-address>.PartnerChoice get-proposal-count)
```

## Security Notes

### Access Control
- Only staked users can create proposals and vote
- Proposal cancellation is restricted to creators and contract owner
- Contract owner is set at deployment and cannot be changed

### Voting Security
- One vote per address per proposal prevents double voting
- Stake-weighted voting prevents Sybil attacks
- Votes are immutable once cast
- Voting power is calculated at vote time based on current stake

### Time-Lock Protections
- Minimum lock period prevents flash loan attacks
- Voting period bounds ensure reasonable decision windows
- Competing proposal window limits prevent last-minute manipulation

### Financial Security
- STX transfers use built-in `stx-transfer?` with proper error handling
- Unstaking validates sufficient balance and lock expiration
- Total staked tracking prevents inconsistent state

### Known Limitations
- Contract owner cannot be transferred or updated
- Votes cannot be changed or withdrawn once cast
- Competing proposals cannot have competing proposals themselves
- No delegation mechanism for voting power

### Audit Recommendations
- Conduct formal security audit before mainnet deployment
- Implement comprehensive test coverage for all edge cases
- Consider adding emergency pause functionality
- Monitor for unusual voting patterns post-deployment

### Best Practices for Users
- Verify proposal details before voting
- Understand lock periods before staking
- Review competing proposals before voting
- Wait for finalization before relying on results

## License

This project is licensed under the MIT License. See the LICENSE file for details.
