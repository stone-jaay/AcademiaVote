# AcademiaVote

A DAO-native governance protocol for university governance and student organization decisions featuring role-based voting and multi-tiered approval workflows.

## Overview

AcademiaVote is a Clarity smart contract built on the Stacks blockchain that enables democratic decision-making in academic institutions. The protocol implements a sophisticated multi-tiered approval system where proposals must pass through different governance levels (students, faculty, administration, and board) based on their scope and impact.

## Features

- **Role-Based Access Control**: Four distinct roles (Student, Faculty, Admin, Board) with granular permission management
- **Multi-Tiered Approval Workflows**: Proposals progress through configurable governance tiers with tier-specific voting requirements
- **Flexible Voting System**: Support for "for", "against", and "abstain" votes with customizable thresholds per tier
- **Dynamic Proposal Management**: Create, vote on, advance, execute, and cancel proposals with comprehensive state tracking
- **Quorum and Threshold Enforcement**: Each tier has configurable approval percentages and minimum vote requirements
- **Time-Bound Voting Periods**: Proposals have defined start and end blocks to ensure timely decision-making
- **Transparent Vote Tracking**: All votes are permanently recorded on-chain for full auditability

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Proposal Duration**: 1440 blocks (approximately 10 days)

### Role Definitions

| Role | Value | Description |
|------|-------|-------------|
| ROLE-STUDENT | 1 | Student body members |
| ROLE-FACULTY | 2 | Faculty members |
| ROLE-ADMIN | 3 | Administrative staff |
| ROLE-BOARD | 4 | Board of directors/trustees |

### Tier Thresholds

| Tier | Approval Required | Quorum | Description |
|------|------------------|--------|-------------|
| TIER-STUDENT | 50% | 10 votes | Student-level decisions |
| TIER-FACULTY | 60% | 5 votes | Faculty-level decisions |
| TIER-ADMIN | 70% | 3 votes | Administrative decisions |
| TIER-BOARD | 75% | 3 votes | Board-level decisions |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AcademiaVote
```

2. Navigate to the contract directory:
```bash
cd AcademiaVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests with Clarinet:
```bash
clarinet test
```

5. Start the Clarinet console for interactive testing:
```bash
clarinet console
```

## Usage Examples

### Initialize the Contract

Before using the contract, the contract owner must initialize tier thresholds:

```clarity
(contract-call? .AcademiaVote initialize-thresholds)
```

### Grant Roles to Members

The contract owner assigns roles to participants:

```clarity
;; Grant student role
(contract-call? .AcademiaVote grant-role 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Grant faculty role
(contract-call? .AcademiaVote grant-role 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)

;; Grant admin role
(contract-call? .AcademiaVote grant-role 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u3)

;; Grant board role
(contract-call? .AcademiaVote grant-role 'ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND u4)
```

### Create a Proposal

Any member with at least a student role can create proposals:

```clarity
(contract-call? .AcademiaVote create-proposal
    "Campus Sustainability Initiative"
    u"Proposal to implement comprehensive recycling program across all campus buildings with dedicated funding and student oversight committee."
    u2  ;; max-tier: requires approval through faculty tier
)
```

### Cast Votes

Members vote on proposals at the current tier if they have the appropriate role:

```clarity
;; Vote "for"
(contract-call? .AcademiaVote cast-vote u1 "for")

;; Vote "against"
(contract-call? .AcademiaVote cast-vote u1 "against")

;; Vote "abstain"
(contract-call? .AcademiaVote cast-vote u1 "abstain")
```

### Advance Proposal to Next Tier

Once a tier's requirements are met, advance the proposal:

```clarity
(contract-call? .AcademiaVote advance-to-next-tier u1)
```

### Execute Approved Proposal

After all required tiers approve, execute the proposal:

```clarity
(contract-call? .AcademiaVote execute-proposal u1)
```

### Query Proposal Information

Read proposal details and voting status:

```clarity
;; Get proposal details
(contract-call? .AcademiaVote get-proposal u1)

;; Get tier voting data
(contract-call? .AcademiaVote get-tier-votes u1 u1)

;; Check if member has role
(contract-call? .AcademiaVote has-role 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Get total proposal count
(contract-call? .AcademiaVote get-proposal-count)

;; Check if tier can advance
(contract-call? .AcademiaVote can-advance-tier u1)
```

## Contract Functions Documentation

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns proposal data for the specified proposal ID.

**Returns**: Optional proposal map with fields: proposer, title, description, start-block, end-block, current-tier, max-tier, executed, cancelled

#### get-tier-votes
```clarity
(get-tier-votes (proposal-id uint) (tier uint))
```
Returns voting statistics for a specific proposal tier.

**Returns**: Optional map with votes-for, votes-against, votes-abstain, required-approvals, tier-completed

#### get-vote
```clarity
(get-vote (proposal-id uint) (tier uint) (voter principal))
```
Returns the vote cast by a specific voter in a proposal tier.

**Returns**: Optional map with vote choice

#### has-role
```clarity
(has-role (member principal) (role uint))
```
Checks if a member has a specific role.

**Returns**: Boolean

#### get-proposal-count
```clarity
(get-proposal-count)
```
Returns the total number of proposals created.

**Returns**: uint

#### get-tier-threshold
```clarity
(get-tier-threshold (tier uint))
```
Returns the approval threshold and quorum for a specific tier.

**Returns**: Optional map with threshold and quorum values

#### is-proposal-active-at-height
```clarity
(is-proposal-active-at-height (proposal-id uint) (height uint))
```
Checks if a proposal is active at a specific block height.

**Returns**: Boolean

#### can-advance-tier
```clarity
(can-advance-tier (proposal-id uint))
```
Checks if a proposal's current tier is completed and ready to advance.

**Returns**: Boolean

### Public Functions

#### initialize-thresholds
```clarity
(initialize-thresholds)
```
Initializes default tier thresholds. Only callable by contract owner.

**Authorization**: Contract owner only

**Returns**: (ok true) on success

#### grant-role
```clarity
(grant-role (member principal) (role uint))
```
Grants a role to a member. Members can have multiple roles.

**Authorization**: Contract owner only

**Parameters**:
- member: Principal address to grant role to
- role: Role identifier (1-4)

**Returns**: (ok true) on success

#### revoke-role
```clarity
(revoke-role (member principal) (role uint))
```
Revokes a role from a member.

**Authorization**: Contract owner only

**Parameters**:
- member: Principal address to revoke role from
- role: Role identifier (1-4)

**Returns**: (ok true) on success

#### create-proposal
```clarity
(create-proposal (title (string-ascii 100)) (description (string-utf8 500)) (max-tier uint))
```
Creates a new proposal.

**Authorization**: Members with at least ROLE-STUDENT

**Parameters**:
- title: Proposal title (max 100 ASCII characters)
- description: Proposal description (max 500 UTF-8 characters)
- max-tier: Highest tier requiring approval (1-4)

**Returns**: (ok proposal-id) on success

#### cast-vote
```clarity
(cast-vote (proposal-id uint) (vote-choice (string-ascii 10)))
```
Casts a vote on an active proposal at the current tier.

**Authorization**: Members with role matching current tier

**Parameters**:
- proposal-id: ID of proposal to vote on
- vote-choice: "for", "against", or "abstain"

**Returns**: (ok true) on success

**Restrictions**:
- Proposal must be active
- Voter must have appropriate role for current tier
- Voter cannot vote twice in the same tier

#### advance-to-next-tier
```clarity
(advance-to-next-tier (proposal-id uint))
```
Advances a proposal to the next governance tier.

**Parameters**:
- proposal-id: ID of proposal to advance

**Returns**: (ok next-tier) on success

**Requirements**:
- Current tier must be completed (met threshold and quorum)
- Proposal must not be at max tier

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Executes a proposal after all required tiers have approved it.

**Parameters**:
- proposal-id: ID of proposal to execute

**Returns**: (ok true) on success

**Requirements**:
- All tiers up to max-tier must be completed
- Proposal must not already be executed

#### cancel-proposal
```clarity
(cancel-proposal (proposal-id uint))
```
Cancels a proposal.

**Authorization**: Proposal creator or contract owner

**Parameters**:
- proposal-id: ID of proposal to cancel

**Returns**: (ok true) on success

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract:
```bash
# Call initialize-thresholds function after deployment
```

### Mainnet Deployment

1. Configure your Stacks wallet in `settings/Mainnet.toml`

2. Review and test thoroughly on testnet first

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Initialize the contract with production settings

5. Grant initial roles to founding members

### Post-Deployment Checklist

- [ ] Verify contract deployment on explorer
- [ ] Call initialize-thresholds function
- [ ] Grant roles to initial governance members
- [ ] Create and test a sample proposal
- [ ] Verify voting mechanics work correctly
- [ ] Document contract address for frontend integration

## Security Notes

### Access Control

- Only the contract owner can grant/revoke roles and initialize thresholds
- Role-based permissions prevent unauthorized voting
- Multi-tier approval ensures checks and balances

### Vote Integrity

- Each member can only vote once per tier
- Votes are immutable once cast
- All voting data is permanently stored on-chain

### Proposal Safety

- Proposals have time limits to prevent indefinite pending states
- Proposers and contract owner can cancel proposals if needed
- Executed proposals cannot be modified or re-executed

### Best Practices

1. **Role Management**: Carefully manage role assignments and regularly audit member roles
2. **Tier Configuration**: Set appropriate thresholds and quorums based on governance size
3. **Proposal Scope**: Match max-tier to the impact level of the proposal
4. **Time Management**: Monitor proposal expiration blocks
5. **Testing**: Thoroughly test all governance scenarios on testnet before mainnet deployment
6. **Quorum Settings**: Ensure quorum requirements are achievable with active member counts

### Known Limitations

- Proposals cannot be modified after creation
- Tier thresholds are set globally and cannot be customized per proposal
- No delegation mechanism for voting power
- Block height based timing may vary with network conditions
- Members must manually check and advance proposals through tiers

### Audit Recommendations

Before production use, consider:
- Professional smart contract security audit
- Formal verification of critical functions
- Stress testing with high proposal volumes
- Governance parameter optimization based on organization size
- Emergency pause/upgrade mechanism evaluation

## License

This project is provided as-is for educational and governance purposes.

## Support and Contribution

For questions, issues, or contributions, please refer to the project repository.

## Contract Information

- **Contract Name**: AcademiaVote
- **Version**: 1.0.0
- **Clarity Version**: 3
