# StandardsProtocol

A decentralized voting smart contract for institutional standards regulation, enabling transparent decision-making through faculty-administration participation with oracle-based verification on the Stacks blockchain.

## Overview

StandardsProtocol is a Clarity smart contract designed to facilitate democratic governance of institutional standards and regulations. The protocol implements a weighted voting system where faculty, administrators, and students can propose and vote on institutional policies with oracle verification for added transparency and accountability.

## Features

- **Role-Based Participation**: Three-tier participant system (faculty, admin, student) with weighted voting rights
- **Proposal Management**: Create, vote on, and finalize standards proposals with time-bound voting periods
- **Weighted Voting System**:
  - Administrators: 3 votes
  - Faculty: 2 votes
  - Students: 1 vote
- **Oracle Integration**: External oracles can verify proposals with supplementary data
- **Transparent Governance**: All votes and proposals are recorded immutably on-chain
- **Time-Bound Voting**: Configurable voting periods (default: ~10 days)
- **Proposal States**: Active, approved, or rejected based on vote outcomes
- **One Vote Per Participant**: Ensures fair democratic process

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Default Voting Period**: 1440 blocks (~10 days assuming 10-minute blocks)

### Data Structures

#### Participants
```clarity
{
  role: (string-ascii 20),      // "faculty", "admin", or "student"
  active: bool,                  // Active status
  registered-at: uint            // Registration block height
}
```

#### Proposals
```clarity
{
  title: (string-utf8 100),
  description: (string-utf8 500),
  proposer: principal,
  created-at: uint,
  voting-ends-at: uint,
  status: (string-ascii 20),     // "active", "approved", or "rejected"
  votes-for: uint,
  votes-against: uint,
  oracle-verified: bool,
  oracle-data: (optional (string-utf8 200))
}
```

#### Votes
```clarity
{
  vote: bool,                    // true = for, false = against
  voted-at: uint,
  weight: uint                   // Voting power based on role
}
```

#### Oracles
```clarity
{
  active: bool,
  reputation: uint               // Initialized at 100
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StandardsProtocol
```

2. Navigate to the contract directory:
```bash
cd StandardsProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Participant

Only the contract owner can register participants:

```clarity
(contract-call? .StandardsProtocol register-participant 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM "faculty")
```

### Create a Proposal

Any active participant can create a proposal:

```clarity
(contract-call? .StandardsProtocol create-proposal
  u"New Academic Integrity Policy"
  u"Proposal to update academic integrity standards to address AI-assisted work, including clear guidelines for acceptable use and citation requirements.")
```

### Vote on a Proposal

Active participants cast weighted votes:

```clarity
;; Vote in favor (true)
(contract-call? .StandardsProtocol vote u0 true)

;; Vote against (false)
(contract-call? .StandardsProtocol vote u0 false)
```

### Oracle Verification

Registered oracles can verify proposals with external data:

```clarity
(contract-call? .StandardsProtocol oracle-verify
  u0
  u"Verified: Complies with accreditation standards WASC-2024-SEC-3")
```

### Finalize a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .StandardsProtocol finalize-proposal u0)
```

### Query Functions

```clarity
;; Get proposal details
(contract-call? .StandardsProtocol get-proposal u0)

;; Get participant information
(contract-call? .StandardsProtocol get-participant 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote information
(contract-call? .StandardsProtocol get-vote u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal results
(contract-call? .StandardsProtocol get-proposal-results u0)

;; Check if proposal is approved
(contract-call? .StandardsProtocol is-proposal-approved u0)

;; Get total proposal count
(contract-call? .StandardsProtocol get-proposal-count)

;; Get voting period
(contract-call? .StandardsProtocol get-voting-period)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**register-participant**
- **Purpose**: Register a new participant with a specific role
- **Access**: Contract owner only
- **Parameters**:
  - `participant` (principal): Address to register
  - `role` (string-ascii 20): "faculty", "admin", or "student"
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only` (u100): Caller is not contract owner
  - `err-invalid-role` (u105): Invalid role specified

**deactivate-participant**
- **Purpose**: Deactivate a registered participant
- **Access**: Contract owner only
- **Parameters**:
  - `participant` (principal): Address to deactivate
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only` (u100): Caller is not contract owner
  - `err-not-authorized` (u101): Participant not found

**register-oracle**
- **Purpose**: Register an external oracle for proposal verification
- **Access**: Contract owner only
- **Parameters**:
  - `oracle` (principal): Oracle address
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only` (u100): Caller is not contract owner

**set-voting-period**
- **Purpose**: Update the default voting period duration
- **Access**: Contract owner only
- **Parameters**:
  - `new-period` (uint): New voting period in blocks
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-owner-only` (u100): Caller is not contract owner

#### Governance Functions

**create-proposal**
- **Purpose**: Create a new standards proposal
- **Access**: Active participants only
- **Parameters**:
  - `title` (string-utf8 100): Proposal title
  - `description` (string-utf8 500): Detailed description
- **Returns**: `(response uint uint)` - Returns proposal ID
- **Errors**:
  - `err-not-authorized` (u101): Caller not registered or inactive

**vote**
- **Purpose**: Cast a vote on an active proposal
- **Access**: Active participants only
- **Parameters**:
  - `proposal-id` (uint): Proposal identifier
  - `vote-for` (bool): true for approval, false for rejection
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-proposal-not-found` (u103): Invalid proposal ID
  - `err-not-authorized` (u101): Caller not registered or inactive
  - `err-proposal-closed` (u104): Voting period ended or proposal finalized
  - `err-already-voted` (u102): Participant already voted

**oracle-verify**
- **Purpose**: Submit verification data for a proposal
- **Access**: Active oracles only
- **Parameters**:
  - `proposal-id` (uint): Proposal identifier
  - `verification-data` (string-utf8 200): Verification information
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-proposal-not-found` (u103): Invalid proposal ID
  - `err-not-oracle` (u106): Caller is not a registered oracle

**finalize-proposal**
- **Purpose**: Close voting and determine proposal outcome
- **Access**: Public (after voting period ends)
- **Parameters**:
  - `proposal-id` (uint): Proposal identifier
- **Returns**: `(response bool uint)`
- **Errors**:
  - `err-proposal-not-found` (u103): Invalid proposal ID
  - `err-proposal-closed` (u104): Already finalized
  - `err-proposal-active` (u107): Voting period not yet ended

### Read-Only Functions

**get-participant**
- **Purpose**: Retrieve participant details
- **Parameters**: `participant` (principal)
- **Returns**: `(optional {...})` - Participant data or none

**get-proposal**
- **Purpose**: Retrieve proposal details
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(optional {...})` - Proposal data or none

**get-vote**
- **Purpose**: Retrieve vote information
- **Parameters**:
  - `proposal-id` (uint)
  - `voter` (principal)
- **Returns**: `(optional {...})` - Vote data or none

**get-oracle**
- **Purpose**: Retrieve oracle details
- **Parameters**: `oracle` (principal)
- **Returns**: `(optional {...})` - Oracle data or none

**get-proposal-count**
- **Purpose**: Get total number of proposals created
- **Returns**: `(response uint uint)`

**get-voting-period**
- **Purpose**: Get current voting period duration
- **Returns**: `(response uint uint)`

**is-proposal-approved**
- **Purpose**: Check if a proposal was approved
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response bool uint)`

**get-proposal-results**
- **Purpose**: Get voting results for a proposal
- **Parameters**: `proposal-id` (uint)
- **Returns**: `(response {...} uint)` - Vote tallies and status

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment:
```bash
clarinet deployments check --mainnet
```

### Post-Deployment Steps

1. **Register Initial Participants**:
```clarity
(contract-call? .StandardsProtocol register-participant '<admin-address> "admin")
(contract-call? .StandardsProtocol register-participant '<faculty-address> "faculty")
```

2. **Register Oracles** (if using external verification):
```clarity
(contract-call? .StandardsProtocol register-oracle '<oracle-address>)
```

3. **Configure Voting Period** (optional):
```clarity
(contract-call? .StandardsProtocol set-voting-period u2880) ;; ~20 days
```

## Security Notes

### Access Control

- **Owner-Only Functions**: Only the contract deployer can register/deactivate participants, register oracles, and modify voting periods
- **Participant Validation**: All governance functions verify participant registration and active status
- **One Vote Rule**: Each participant can only vote once per proposal, enforced by the contract
- **Time-Lock Mechanism**: Proposals cannot be finalized until the voting period expires

### Best Practices

1. **Participant Management**:
   - Regularly audit active participants
   - Deactivate participants who leave the institution
   - Verify participant roles match institutional roles

2. **Proposal Creation**:
   - Provide clear, detailed descriptions
   - Include specific implementation details
   - Reference existing policies where applicable

3. **Oracle Integration**:
   - Use reputable oracles with proven track records
   - Verify oracle data independently when possible
   - Consider requiring multiple oracle verifications for critical proposals

4. **Voting Period**:
   - Set appropriate durations for proposal complexity
   - Ensure adequate time for participant deliberation
   - Consider institutional calendars (avoid holidays/breaks)

### Known Limitations

- **Immutable Votes**: Once cast, votes cannot be changed
- **Fixed Vote Weights**: Role-based weights are hardcoded
- **No Vote Delegation**: Participants must vote directly
- **Single Oracle Verification**: One oracle verification per proposal
- **No Quorum Requirement**: Proposals pass based on vote differential, not participation rate

### Audit Recommendations

Before production deployment, consider:
- Formal security audit of smart contract logic
- Integration testing with oracle systems
- Governance simulation with multiple scenarios
- Emergency pause mechanism for critical vulnerabilities
- Upgrade path consideration for future enhancements

## License

This project is provided as-is for educational and institutional use. Ensure compliance with your institution's policies and applicable regulations before deployment.

## Support

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

---

**Version**: 1.0.0
**Last Updated**: 2026-02-16
**Blockchain**: Stacks
**Language**: Clarity 3
