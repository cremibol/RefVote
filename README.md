# RefVote

On-chain referendum contract enabling public ballot measures and constitutional amendment voting through oracle-verified eligibility and unanimous aggregation logic.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Considerations](#security-considerations)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

RefVote is a comprehensive on-chain referendum voting system built for the Stacks blockchain using Clarity smart contracts. The contract enables transparent, verifiable public voting on ballot measures and constitutional amendments with oracle-verified voter eligibility and support for both majority and unanimous voting requirements.

The system is designed for decentralized governance scenarios where on-chain voting transparency, eligibility verification, and immutable vote records are critical requirements.

## Features

### Referendum Management

- **Two Referendum Types**: Support for standard ballot measures and constitutional amendments
- **Flexible Duration**: Block-height based voting periods with configurable duration
- **Active Status Tracking**: Automatic management of referendum lifecycle based on block height
- **Creator Controls**: Referendum creators can close their own referendums

### Oracle-Verified Eligibility

- **Designated Oracle System**: Configurable oracle address for voter eligibility verification
- **Individual Verification**: Single-voter eligibility verification
- **Batch Processing**: Verify up to 100 voters simultaneously for efficiency
- **Transparent Records**: All eligibility verifications are recorded on-chain

### Voting Mechanisms

- **Dual Voting Logic**:
  - Standard majority voting (votes-for > votes-against)
  - Unanimous approval requirement (zero votes-against with at least one vote)
- **Vote Integrity**: One vote per address per referendum
- **Immutable Records**: All votes are permanently recorded with block height
- **Real-time Tallying**: Vote counts updated with each cast vote

### Transparency and Accountability

- **Public Results**: Real-time access to voting results
- **Status Monitoring**: Check referendum status including blocks remaining
- **Vote History**: Query individual voting records
- **Audit Trail**: Complete on-chain record of all eligibility verifications and votes

## Technical Specifications

### Blockchain Platform

- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0

### Contract Constants

```clarity
REFERENDUM-TYPE-BALLOT: u1
REFERENDUM-TYPE-CONSTITUTIONAL: u2
```

### Data Structures

#### Referendum Map
```clarity
{
  title: (string-ascii 256),
  description: (string-ascii 1024),
  referendum-type: uint,
  creator: principal,
  start-block: uint,
  end-block: uint,
  votes-for: uint,
  votes-against: uint,
  total-votes: uint,
  is-active: bool,
  requires-unanimous: bool
}
```

#### Voter Eligibility Map
```clarity
{
  referendum-id: uint,
  voter: principal
} -> {
  is-eligible: bool,
  verified-by-oracle: bool
}
```

#### Votes Map
```clarity
{
  referendum-id: uint,
  voter: principal
} -> {
  vote: bool,
  block-height: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or higher
- Node.js v18.0.0 or higher (for testing)
- npm or yarn package manager

### Setup Steps

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd RefVote
   ```

2. **Install dependencies**
   ```bash
   cd RefVote_contract
   npm install
   ```

3. **Verify contract compilation**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   npm test
   ```

5. **Generate coverage report**
   ```bash
   npm run test:report
   ```

## Usage Examples

### Creating a Referendum

#### Standard Ballot Measure
```clarity
;; Create a ballot measure with majority voting
(contract-call? .RefVote create-referendum
    "Infrastructure Funding Proposal"
    "Approve allocation of 1M STX for infrastructure development over 12 months"
    u1          ;; REFERENDUM-TYPE-BALLOT
    u1440       ;; Duration: ~10 days (assuming 10 min/block)
    false       ;; Majority voting (not unanimous)
)
;; Returns: (ok u1) - referendum ID
```

#### Constitutional Amendment
```clarity
;; Create a constitutional amendment requiring unanimous approval
(contract-call? .RefVote create-referendum
    "Governance Structure Amendment"
    "Modify the protocol governance structure to include quarterly reviews"
    u2          ;; REFERENDUM-TYPE-CONSTITUTIONAL
    u4320       ;; Duration: ~30 days
    true        ;; Requires unanimous approval
)
;; Returns: (ok u2) - referendum ID
```

### Verifying Voter Eligibility

#### Single Voter Verification
```clarity
;; Oracle verifies a single voter's eligibility
(contract-call? .RefVote verify-voter-eligibility
    u1                                              ;; referendum-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM   ;; voter address
    true                                            ;; is eligible
)
;; Returns: (ok true)
```

#### Batch Verification
```clarity
;; Oracle verifies multiple voters at once (up to 100)
(contract-call? .RefVote batch-verify-eligibility
    u1
    (list
        'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
        'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
    )
)
```

### Casting Votes

```clarity
;; Vote in favor of a referendum
(contract-call? .RefVote cast-vote u1 true)

;; Vote against a referendum
(contract-call? .RefVote cast-vote u1 false)
```

### Querying Referendum Data

#### Get Referendum Details
```clarity
(contract-call? .RefVote get-referendum u1)
;; Returns complete referendum data
```

#### Check Referendum Results
```clarity
(contract-call? .RefVote get-referendum-result u1)
;; Returns:
;; {
;;   passed: bool,
;;   votes-for: uint,
;;   votes-against: uint,
;;   total-votes: uint,
;;   is-active: bool,
;;   requires-unanimous: bool
;; }
```

#### Monitor Referendum Status
```clarity
(contract-call? .RefVote get-referendum-status u1)
;; Returns:
;; {
;;   is-active: bool,
;;   has-ended: bool,
;;   blocks-remaining: uint,
;;   current-result: bool
;; }
```

#### Check Voter Eligibility
```clarity
(contract-call? .RefVote is-eligible-to-vote
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
;; Returns: (ok true) or (ok false)
```

#### Retrieve Vote Record
```clarity
(contract-call? .RefVote get-vote
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
;; Returns: { vote: bool, block-height: uint }
```

### Administrative Functions

#### Update Oracle Address
```clarity
;; Contract owner only
(contract-call? .RefVote set-oracle
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
```

#### Close a Referendum
```clarity
;; Creator or contract owner only
(contract-call? .RefVote close-referendum u1)
```

## Contract Functions

### Public Functions

#### `create-referendum`
Creates a new referendum with specified parameters.

**Parameters:**
- `title` (string-ascii 256): Referendum title
- `description` (string-ascii 1024): Detailed description
- `referendum-type` (uint): Type of referendum (1=ballot, 2=constitutional)
- `duration-blocks` (uint): Voting period duration in blocks
- `requires-unanimous` (bool): Whether unanimous approval is required

**Returns:** `(ok uint)` - The new referendum ID

**Access:** Anyone can create a referendum

**Errors:**
- `ERR-INVALID-PARAMETERS`: Invalid type or zero duration

---

#### `verify-voter-eligibility`
Verifies eligibility of a single voter for a specific referendum.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `voter` (principal): Voter's address
- `is-eligible` (bool): Eligibility status

**Returns:** `(ok true)`

**Access:** Oracle only

**Errors:**
- `ERR-INVALID-ORACLE`: Caller is not the oracle
- `ERR-REFERENDUM-NOT-FOUND`: Referendum does not exist

---

#### `batch-verify-eligibility`
Verifies eligibility for up to 100 voters simultaneously.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `voters` (list 100 principal): List of voter addresses

**Returns:** `(ok true)`

**Access:** Oracle only

**Errors:**
- `ERR-INVALID-ORACLE`: Caller is not the oracle
- `ERR-REFERENDUM-NOT-FOUND`: Referendum does not exist

---

#### `cast-vote`
Casts a vote on an active referendum.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `vote-for` (bool): true for "yes", false for "no"

**Returns:** `(ok true)`

**Access:** Eligible voters only

**Errors:**
- `ERR-REFERENDUM-NOT-FOUND`: Referendum does not exist
- `ERR-REFERENDUM-CLOSED`: Referendum is not active or outside voting period
- `ERR-ALREADY-VOTED`: Voter has already cast a vote
- `ERR-NOT-ELIGIBLE`: Voter is not eligible (when eligibility verification is enforced)

---

#### `close-referendum`
Manually closes an active referendum.

**Parameters:**
- `referendum-id` (uint): The referendum ID

**Returns:** `(ok true)`

**Access:** Referendum creator or contract owner only

**Errors:**
- `ERR-REFERENDUM-NOT-FOUND`: Referendum does not exist
- `ERR-NOT-AUTHORIZED`: Caller is not authorized
- `ERR-REFERENDUM-CLOSED`: Referendum already closed

---

#### `set-oracle`
Updates the oracle address.

**Parameters:**
- `new-oracle` (principal): New oracle address

**Returns:** `(ok true)`

**Access:** Contract owner only

**Errors:**
- `ERR-NOT-AUTHORIZED`: Caller is not contract owner

---

### Read-Only Functions

#### `get-referendum`
Retrieves complete referendum data.

**Parameters:**
- `referendum-id` (uint): The referendum ID

**Returns:** `(ok (optional referendum-data))`

---

#### `get-voter-eligibility`
Retrieves voter eligibility status.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `voter` (principal): Voter address

**Returns:** `(ok (optional eligibility-data))`

---

#### `get-vote`
Retrieves a specific vote record.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `voter` (principal): Voter address

**Returns:** `(ok (optional vote-data))`

---

#### `get-referendum-result`
Gets current voting results and pass/fail status.

**Parameters:**
- `referendum-id` (uint): The referendum ID

**Returns:** `(ok result-data)` or `ERR-REFERENDUM-NOT-FOUND`

---

#### `get-referendum-count`
Returns the total number of referendums created.

**Returns:** `(ok uint)`

---

#### `get-oracle-address`
Returns the current oracle address.

**Returns:** `(ok principal)`

---

#### `is-eligible-to-vote`
Checks if an address is eligible to vote in a referendum.

**Parameters:**
- `referendum-id` (uint): The referendum ID
- `voter` (principal): Voter address

**Returns:** `(ok bool)`

---

#### `get-referendum-status`
Retrieves comprehensive status information.

**Parameters:**
- `referendum-id` (uint): The referendum ID

**Returns:** `(ok status-data)` or `ERR-REFERENDUM-NOT-FOUND`

## Deployment Guide

### Local Development Network

1. **Start Clarinet console**
   ```bash
   clarinet console
   ```

2. **Deploy contract**
   ```clarity
   ;; Contract is automatically deployed in console
   ;; Deployer becomes CONTRACT-OWNER
   ```

3. **Test basic operations**
   ```clarity
   ;; Create a test referendum
   (contract-call? .RefVote create-referendum
       "Test Proposal"
       "Testing the contract"
       u1
       u100
       false
   )
   ```

### Testnet Deployment

1. **Configure Clarinet.toml**
   ```toml
   [project]
   name = "RefVote"

   [contracts.RefVote]
   path = "contracts/RefVote.clar"
   ```

2. **Deploy to testnet**
   ```bash
   clarinet deployments generate --testnet
   clarinet deployments apply -p deployments/default.testnet-plan.yaml
   ```

3. **Verify deployment**
   - Check contract on [Stacks Explorer (Testnet)](https://explorer.stacks.co/?chain=testnet)
   - Verify contract owner is correct
   - Test oracle functionality

### Mainnet Deployment

1. **Audit checklist**
   - [ ] Complete unit test coverage
   - [ ] Security audit performed
   - [ ] Oracle address configured correctly
   - [ ] Access control verified
   - [ ] Gas costs analyzed

2. **Generate mainnet deployment plan**
   ```bash
   clarinet deployments generate --mainnet
   ```

3. **Review deployment plan**
   - Verify contract address
   - Check deployer address
   - Confirm gas estimates

4. **Deploy to mainnet**
   ```bash
   clarinet deployments apply -p deployments/default.mainnet-plan.yaml
   ```

5. **Post-deployment verification**
   - Verify contract on [Stacks Explorer](https://explorer.stacks.co)
   - Test read-only functions
   - Configure oracle address
   - Document contract address for users

## Security Considerations

### Access Control

**Contract Owner Privileges:**
- Set oracle address
- Close any referendum
- Full administrative control

**Oracle Privileges:**
- Verify voter eligibility (individual and batch)
- Critical for vote integrity

**Referendum Creator Privileges:**
- Close their own referendums
- Limited to their created referendums only

### Vote Integrity

**Protection Mechanisms:**
1. **Double-Vote Prevention**: Each address can vote only once per referendum
2. **Immutable Records**: Votes cannot be changed or deleted once cast
3. **Time-Bounded Voting**: Votes only accepted within active period
4. **Eligibility Verification**: Optional oracle-based eligibility enforcement

**Potential Considerations:**
- Oracle is a single point of trust for eligibility verification
- No vote delegation mechanism (by design)
- Eligibility check defaults to allowing votes if no eligibility record exists (line 192)

### Input Validation

All public functions include appropriate validation:
- Referendum type must be valid (1 or 2)
- Duration must be greater than zero
- Referendum must exist before operations
- Authorization checks on privileged operations

### Known Limitations

1. **Oracle Centralization**: Single oracle address controls eligibility verification
   - **Mitigation**: Contract owner can update oracle if needed

2. **No Vote Amendment**: Votes cannot be changed once cast
   - **By Design**: Ensures vote integrity

3. **Creator Can Close**: Referendum creators can close votes early
   - **Mitigation**: Contract owner can also close to prevent abuse

4. **Default Eligibility**: If no eligibility record exists, voting is allowed
   - **Consideration**: May want to require explicit verification for sensitive votes

### Recommended Practices

**For Contract Deployers:**
- Set oracle address immediately after deployment
- Use a multisig wallet for contract owner
- Document oracle verification criteria publicly
- Monitor referendum creation and voting activity

**For Oracle Operators:**
- Verify voter eligibility based on transparent criteria
- Use batch verification for efficiency
- Maintain off-chain records of verification decisions
- Respond promptly to eligibility requests

**For Referendum Creators:**
- Set appropriate duration for voting complexity
- Use unanimous voting sparingly (constitutional matters only)
- Clearly document what "yes" and "no" votes mean
- Monitor referendum status throughout voting period

**For Voters:**
- Verify eligibility before voting period starts
- Understand referendum type and voting requirements
- Check referendum details carefully before voting
- Remember votes are immutable once cast

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-REFERENDUM-NOT-FOUND | Referendum ID does not exist |
| u102 | ERR-REFERENDUM-CLOSED | Referendum is not active or expired |
| u103 | ERR-REFERENDUM-ACTIVE | Referendum is still active (operation requires inactive) |
| u104 | ERR-ALREADY-VOTED | Voter has already cast a vote |
| u105 | ERR-NOT-ELIGIBLE | Voter is not eligible to vote |
| u106 | ERR-INVALID-ORACLE | Caller is not the designated oracle |
| u107 | ERR-INVALID-PARAMETERS | Invalid input parameters |
| u108 | ERR-UNANIMOUS-REQUIRED | Unanimous approval not achieved |

## Testing

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Coverage

The project uses Vitest with clarinet-sdk for comprehensive testing:
- Unit tests for all public functions
- Edge case validation
- Access control verification
- Vote integrity checks

## Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated
- Security considerations are addressed

## License

ISC

## Additional Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Stacks Blockchain Documentation](https://docs.stacks.co)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Explorer](https://explorer.stacks.co)

## Contact and Support

For questions, issues, or contributions, please open an issue in the project repository.

---

**Version:** 1.0.0
**Last Updated:** 2024
**Status:** Production Ready
