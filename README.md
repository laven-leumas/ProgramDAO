# ProgramDAO

Decentralized voting contract for academic program approval featuring multi-stakeholder participation and transparent accreditation decision recording on the Stacks blockchain.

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

ProgramDAO is a decentralized autonomous organization (DAO) smart contract built in Clarity for the Stacks blockchain. It enables transparent, weighted voting for academic program approval decisions, incorporating multiple stakeholder roles with different voting weights to ensure balanced representation in accreditation decisions.

The contract supports the complete lifecycle of academic program approval: stakeholder registration, program submission, weighted voting, and permanent accreditation decision recording.

## Features

### Multi-Stakeholder Governance
- Five distinct stakeholder roles: Faculty, Student, Administrator, Accreditor, and Industry
- Role-based voting weights reflecting stakeholder expertise and responsibility
- Owner-controlled stakeholder registration and management

### Weighted Voting System
- Differentiated voting power based on stakeholder role
- Accreditors receive highest weight (5) for domain expertise
- Faculty and Administrators receive moderate weight (3)
- Students and Industry representatives receive standard weight (2)

### Program Lifecycle Management
- Active stakeholders can submit academic programs for approval
- Configurable voting duration (default: ~7 days / 1008 blocks)
- Automatic status tracking: Pending, Approved, or Rejected
- Immutable finalization after voting period ends

### Transparent Accreditation Records
- Permanent on-chain record of all accreditation decisions
- Complete vote tallies preserved for audit purposes
- Quorum tracking for decision validity

### Administrative Controls
- Configurable voting duration and quorum parameters
- Stakeholder activation/deactivation without data loss
- Owner-only administrative functions

## Technical Specifications

| Specification | Details |
|--------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Default Voting Duration | 1008 blocks (~7 days at 10 min/block) |
| Default Quorum | 50% |

### Stakeholder Roles and Vote Weights

| Role | Constant | Weight |
|------|----------|--------|
| Faculty | `ROLE-FACULTY` (u1) | 3 |
| Student | `ROLE-STUDENT` (u2) | 2 |
| Administrator | `ROLE-ADMINISTRATOR` (u3) | 3 |
| Accreditor | `ROLE-ACCREDITOR` (u4) | 5 |
| Industry | `ROLE-INDUSTRY` (u5) | 2 |

### Program Statuses

| Status | Constant | Value |
|--------|----------|-------|
| Pending | `STATUS-PENDING` | u0 |
| Approved | `STATUS-APPROVED` | u1 |
| Rejected | `STATUS-REJECTED` | u2 |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR-NOT-AUTHORIZED` | u100 | Caller lacks permission |
| `ERR-PROGRAM-NOT-FOUND` | u101 | Program ID does not exist |
| `ERR-PROGRAM-ALREADY-EXISTS` | u102 | Program already exists |
| `ERR-ALREADY-VOTED` | u103 | Stakeholder already voted on this program |
| `ERR-VOTING-CLOSED` | u104 | Voting period has ended |
| `ERR-VOTING-STILL-OPEN` | u105 | Cannot finalize while voting is open |
| `ERR-NOT-STAKEHOLDER` | u106 | Address is not a registered stakeholder |
| `ERR-INVALID-ROLE` | u107 | Invalid role identifier |
| `ERR-ALREADY-STAKEHOLDER` | u108 | Address already registered |
| `ERR-INVALID-INPUT` | u109 | Invalid input parameters |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/ProgramDAO.git
cd ProgramDAO
```

2. Install dependencies:

```bash
cd ProgramDAO_contract
npm install
```

3. Run tests:

```bash
clarinet test
```

4. Start a local development console:

```bash
clarinet console
```

## Usage Examples

### Registering Stakeholders (Owner Only)

```clarity
;; Register a faculty member
(contract-call? .ProgramDAO register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Register an accreditor
(contract-call? .ProgramDAO register-stakeholder 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u4)
```

### Submitting a Program for Approval

```clarity
;; Submit a new academic program (as registered stakeholder)
(contract-call? .ProgramDAO submit-program
    "Computer Science BSc"
    "Four-year undergraduate program focusing on software engineering, algorithms, and systems design"
)
;; Returns: (ok u1) - the program ID
```

### Casting a Vote

```clarity
;; Vote in favor of program ID 1
(contract-call? .ProgramDAO cast-vote u1 true)

;; Vote against program ID 1
(contract-call? .ProgramDAO cast-vote u1 false)
```

### Finalizing a Program (After Voting Ends)

```clarity
;; Finalize voting and record accreditation decision
(contract-call? .ProgramDAO finalize-program u1)
;; Returns: (ok u1) for approved, (ok u2) for rejected
```

### Reading Program Information

```clarity
;; Get program details
(contract-call? .ProgramDAO get-program u1)

;; Check if voting is still open
(contract-call? .ProgramDAO is-voting-open u1)

;; Get accreditation record after finalization
(contract-call? .ProgramDAO get-accreditation-record u1)
```

## Contract Functions

### Public Functions

#### Stakeholder Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-stakeholder` | `(stakeholder principal) (role uint)` | Register a new stakeholder with specified role (owner only) |
| `deactivate-stakeholder` | `(stakeholder principal)` | Deactivate a stakeholder (owner only) |
| `reactivate-stakeholder` | `(stakeholder principal)` | Reactivate a deactivated stakeholder (owner only) |

#### Program Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-program` | `(name string-ascii 100) (description string-ascii 500)` | Submit a new program for approval |
| `cast-vote` | `(program-id uint) (vote-for bool)` | Cast a weighted vote on a program |
| `finalize-program` | `(program-id uint)` | Finalize voting and record decision |

#### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-voting-duration` | `(new-duration uint)` | Update default voting duration (owner only) |
| `set-min-quorum` | `(new-quorum uint)` | Update minimum quorum percentage (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-stakeholder` | `(stakeholder principal)` | Stakeholder data or none |
| `get-program` | `(program-id uint)` | Program data or none |
| `get-vote` | `(program-id uint) (voter principal)` | Vote data or none |
| `get-accreditation-record` | `(program-id uint)` | Accreditation record or none |
| `get-program-count` | none | Total number of programs |
| `is-voting-open` | `(program-id uint)` | Boolean indicating if voting is active |
| `get-voting-parameters` | none | Current duration and quorum settings |
| `is-stakeholder` | `(address principal)` | Boolean indicating active stakeholder status |
| `get-contract-owner` | none | Contract owner principal |
| `get-role-name` | `(role uint)` | Human-readable role name |
| `get-status-name` | `(status uint)` | Human-readable status name |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet settings in `Clarinet.toml`:

```toml
[project]
name = "ProgramDAO"
requirements = []

[contracts.ProgramDAO]
path = "contracts/ProgramDAO.clar"
```

2. Deploy to testnet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Review all security considerations
3. Generate mainnet deployment plan:

```bash
clarinet deployments generate --mainnet
```

4. Review the generated deployment plan
5. Apply deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Register initial stakeholders using `register-stakeholder`
2. Configure voting parameters if defaults are not suitable
3. Verify contract state using read-only functions

## Security Notes

### Access Control
- Only the contract owner (deployer) can register, deactivate, or reactivate stakeholders
- Only the contract owner can modify voting parameters
- Only active stakeholders can submit programs and cast votes

### Voting Integrity
- Each stakeholder can only vote once per program
- Votes cannot be changed after submission
- Voting cannot occur after the deadline or after finalization
- Programs cannot be finalized until the voting period ends

### Data Immutability
- Finalized program decisions are permanent
- Accreditation records cannot be modified after creation
- Vote history is permanently recorded on-chain

### Best Practices
- Always verify stakeholder addresses before registration
- Test all operations on testnet before mainnet deployment
- Monitor voting periods to ensure timely finalization
- Regularly audit stakeholder list for accuracy

### Known Limitations
- Contract owner cannot be changed after deployment
- Voting duration applies to all new programs (not retroactive)
- No delegation mechanism for voting power
- Programs cannot be canceled once submitted

## Project Structure

```
ProgramDAO/
├── ProgramDAO_contract/
│   ├── contracts/
│   │   └── ProgramDAO.clar    # Main contract
│   ├── tests/                  # Test files
│   ├── settings/               # Deployment settings
│   ├── Clarinet.toml          # Clarinet configuration
│   ├── package.json           # Node dependencies
│   └── vitest.config.js       # Test configuration
└── README.md                   # This file
```

## License

This project is open source. See the repository for license details.

---

Built with Clarity for the Stacks blockchain.
