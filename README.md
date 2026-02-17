# InitiativeDAO

A decentralized governance protocol built on the Stacks blockchain that enables citizens to propose legislative initiatives, vote with staked tokens, and execute approved policies using treasury funds.

## Overview

InitiativeDAO implements a direct democracy mechanism where community members can:
- Stake STX tokens to participate in governance
- Propose new initiatives with funding requirements
- Vote on proposals using stake-weighted voting
- Automatically execute approved initiatives with treasury funding

## Features

- **Stake-Based Governance**: Users stake STX tokens to gain voting power proportional to their stake
- **Citizen-Initiated Proposals**: Any participant with minimum stake can propose new initiatives
- **Time-Bound Voting**: Proposals have a defined voting period (approximately 1 week)
- **Threshold-Based Approval**: Initiatives require 60% approval to pass
- **Automated Execution**: Approved initiatives automatically receive funding from the treasury
- **Transparent Voting**: All votes and stakes are publicly verifiable on-chain
- **Treasury Management**: Self-managed treasury funded by participant stakes

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Minimum Proposal Stake | 1 STX (1,000,000 microSTX) | Required stake to create an initiative |
| Voting Period | 1,008 blocks | Approximately 7 days (10-minute blocks) |
| Approval Threshold | 60% | Percentage of "for" votes required for approval |

### Contract Constants

```clarity
MIN-PROPOSAL-STAKE: u1000000 (1 STX)
VOTING-PERIOD: u1008 blocks (~1 week)
APPROVAL-THRESHOLD: u60 (60%)
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Unauthorized access attempt |
| u101 | ERR-INITIATIVE-NOT-FOUND | Initiative ID does not exist |
| u102 | ERR-ALREADY-VOTED | User has already voted on this initiative |
| u103 | ERR-VOTING-CLOSED | Voting period has ended or not started |
| u104 | ERR-INSUFFICIENT-STAKE | User does not have enough stake |
| u105 | ERR-INITIATIVE-NOT-APPROVED | Initiative did not meet approval threshold |
| u106 | ERR-ALREADY-EXECUTED | Initiative has already been executed |
| u107 | ERR-INSUFFICIENT-TREASURY | Treasury has insufficient funds |
| u108 | ERR-INVALID-AMOUNT | Amount must be greater than zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InitiativeDAO
```

2. Navigate to the contract directory:
```bash
cd InitiativeDAO_contract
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

### 1. Adding Stake

Users must stake STX tokens to participate in governance:

```clarity
(contract-call? .InitiativeDAO add-stake u5000000)
```

This stakes 5 STX tokens, adding them to the treasury and granting voting power.

### 2. Creating an Initiative

Any user with at least 1 STX staked can propose an initiative:

```clarity
(contract-call? .InitiativeDAO create-initiative
    "Community Park Development"
    "Allocate funds to build a new community park with recreational facilities in the downtown area"
    u10000000) ;; Request 10 STX funding
```

### 3. Voting on an Initiative

Vote on a proposal using your staked tokens:

```clarity
;; Vote in favor
(contract-call? .InitiativeDAO vote u1 true)

;; Vote against
(contract-call? .InitiativeDAO vote u1 false)
```

Vote weight is automatically calculated based on your stake at the time of voting.

### 4. Executing an Approved Initiative

After the voting period ends and if the initiative is approved:

```clarity
(contract-call? .InitiativeDAO execute-initiative u1)
```

This transfers the requested funding to the proposer and marks the initiative as executed.

### 5. Withdrawing Stake

Remove your stake when not participating in active votes:

```clarity
(contract-call? .InitiativeDAO withdraw-stake u2000000)
```

This withdraws 2 STX from your stake back to your wallet.

## Contract Functions Documentation

### Public Functions

#### add-stake
```clarity
(add-stake (amount uint)) -> (response bool uint)
```
Stake STX tokens to participate in governance. Tokens are transferred to the contract and added to both your personal stake and the treasury.

**Parameters:**
- `amount`: Amount in microSTX to stake (must be > 0)

**Returns:** `(ok true)` on success

---

#### withdraw-stake
```clarity
(withdraw-stake (amount uint)) -> (response bool uint)
```
Withdraw previously staked tokens. You must have sufficient stake available.

**Parameters:**
- `amount`: Amount in microSTX to withdraw (must be > 0)

**Returns:** `(ok true)` on success

---

#### create-initiative
```clarity
(create-initiative (title (string-ascii 100))
                   (description (string-ascii 500))
                   (funding-amount uint)) -> (response uint uint)
```
Create a new initiative proposal. Requires minimum stake of 1 STX.

**Parameters:**
- `title`: Initiative title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `funding-amount`: Requested funding in microSTX (must be > 0)

**Returns:** Initiative ID on success

---

#### vote
```clarity
(vote (initiative-id uint) (support bool)) -> (response bool uint)
```
Cast a vote on an active initiative. Vote weight equals your current stake.

**Parameters:**
- `initiative-id`: ID of the initiative to vote on
- `support`: `true` to vote for, `false` to vote against

**Returns:** `(ok true)` on success

**Requirements:**
- Must have stake > 0
- Cannot have already voted on this initiative
- Voting period must be active

---

#### execute-initiative
```clarity
(execute-initiative (initiative-id uint)) -> (response bool uint)
```
Execute an approved initiative, transferring funds to the proposer.

**Parameters:**
- `initiative-id`: ID of the initiative to execute

**Returns:** `(ok true)` on success

**Requirements:**
- Voting period must be ended
- Initiative must be approved (>= 60% approval)
- Initiative must not already be executed
- Treasury must have sufficient funds

---

### Read-Only Functions

#### get-initiative
```clarity
(get-initiative (initiative-id uint)) -> (optional initiative-data)
```
Retrieve detailed information about an initiative.

---

#### get-stake
```clarity
(get-stake (user principal)) -> uint
```
Get the current stake amount for a user.

---

#### get-vote
```clarity
(get-vote (initiative-id uint) (voter principal)) -> (optional vote-data)
```
Get vote details for a specific user on an initiative.

---

#### get-treasury-balance
```clarity
(get-treasury-balance) -> (response uint uint)
```
Get the current treasury balance.

---

#### get-initiative-count
```clarity
(get-initiative-count) -> (response uint uint)
```
Get the total number of initiatives created.

---

#### check-initiative-approved
```clarity
(check-initiative-approved (initiative-id uint)) -> (response bool uint)
```
Check if an initiative has met the approval threshold.

---

#### check-voting-active
```clarity
(check-voting-active (initiative-id uint)) -> (response bool uint)
```
Check if voting is currently active for an initiative.

## Deployment Guide

### Local Development (Devnet)

1. Start the local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks Explorer

## Security Considerations

### Auditing
- This contract has not been professionally audited
- Conduct a thorough security audit before mainnet deployment
- Review all functions for potential vulnerabilities

### Known Considerations

1. **Stake Locking**: Stakes are not locked during voting periods. Users can withdraw stake after voting, potentially affecting vote integrity. Consider implementing stake locks for active votes.

2. **Proposal Spam**: The 1 STX minimum stake may not prevent proposal spam. Consider implementing additional mechanisms like proposal fees or reputation systems.

3. **Voting Power**: Vote weight is calculated at vote time, not at proposal creation. Users can increase stake during voting to gain more power.

4. **Treasury Management**: The treasury automatically accepts all stakes. Ensure proper monitoring and governance over treasury usage.

5. **Execution Timing**: Anyone can execute an approved initiative. Consider limiting execution rights to the proposer or implementing a time delay.

6. **Re-entrancy**: The contract uses `try!` for transfers, which provides basic re-entrancy protection. Review all state changes carefully.

### Best Practices

- Start with small stakes and funding amounts during initial testing
- Monitor all proposals and votes for suspicious activity
- Implement additional off-chain governance processes for high-value proposals
- Regularly audit the treasury balance and executed initiatives
- Consider implementing emergency pause functionality for production use
- Establish clear community guidelines for proposal creation

## Project Structure

```
InitiativeDAO/
├── README.md
└── InitiativeDAO_contract/
    ├── Clarinet.toml          # Project configuration
    ├── contracts/
    │   └── InitiativeDAO.clar # Main contract
    ├── settings/
    │   ├── Devnet.toml       # Local development settings
    │   ├── Testnet.toml      # Testnet configuration
    │   └── Mainnet.toml      # Production settings
    ├── tests/                # Contract tests
    ├── package.json          # Node dependencies
    └── vitest.config.js      # Test configuration
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

[Specify License]

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Blockchain](https://www.stacks.co/)
- [Hiro Developer Tools](https://www.hiro.so/)