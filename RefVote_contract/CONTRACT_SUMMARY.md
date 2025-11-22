# RefVote Smart Contract

## Overview
RefVote is a complete on-chain referendum voting system for the Stacks blockchain, implementing oracle-verified eligibility and unanimous aggregation logic for public ballot measures and constitutional amendments.

## Key Features

### 1. **Referendum Types**
- **Ballot Measures** (Type 1): Standard public voting
- **Constitutional Amendments** (Type 2): Critical governance changes

### 2. **Oracle-Verified Eligibility**
- Designated oracle can verify voter eligibility before voting
- Batch verification support for efficient processing
- Prevents unauthorized voting

### 3. **Unanimous Aggregation Logic**
- Referendums can require unanimous approval
- Standard majority voting also supported
- Configurable per referendum

### 4. **Time-Bounded Voting**
- Block-height based voting periods
- Automatic active/inactive status tracking
- Transparent countdown mechanism

## Core Functions

### Public Functions

#### `create-referendum`
Creates a new referendum with:
- Title and description
- Referendum type (ballot or constitutional)
- Duration in blocks
- Unanimous requirement flag

#### `verify-voter-eligibility`
Oracle-only function to verify individual voter eligibility

#### `batch-verify-eligibility`
Oracle-only function to verify up to 100 voters at once

#### `cast-vote`
Allows eligible voters to cast votes (for/against)
- Prevents double voting
- Checks eligibility
- Records vote on-chain

#### `close-referendum`
Allows creator or contract owner to close active referendum

#### `set-oracle`
Contract owner can update the oracle address

### Read-Only Functions

#### `get-referendum`
Returns complete referendum details

#### `get-referendum-result`
Returns voting results and pass/fail status

#### `get-referendum-status`
Returns real-time status including blocks remaining

#### `is-eligible-to-vote`
Checks if a specific address can vote

#### `get-vote`
Returns how a specific voter voted

## Security Features

1. **Access Control**
   - Contract owner privileges
   - Oracle-only verification functions
   - Referendum creator rights

2. **Vote Integrity**
   - One vote per address per referendum
   - Immutable vote records
   - Time-bounded voting periods

3. **Comprehensive Error Handling**
   - 8 distinct error codes
   - Clear error messages
   - Input validation

## Usage Example

```clarity
;; 1. Create a constitutional amendment referendum
(contract-call? .RefVote create-referendum 
    "Amendment 1" 
    "Proposal to modify governance structure"
    u2  ;; Constitutional type
    u1440  ;; ~10 days at 10 min/block
    true  ;; Requires unanimous approval
)

;; 2. Oracle verifies eligible voters
(contract-call? .RefVote verify-voter-eligibility 
    u1  ;; referendum-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    true  ;; is eligible
)

;; 3. Eligible voter casts vote
(contract-call? .RefVote cast-vote 
    u1  ;; referendum-id
    true  ;; vote for
)

;; 4. Check results
(contract-call? .RefVote get-referendum-result u1)
```

## Contract Status
✅ Successfully compiled with Clarinet
✅ Clarity version 3 compatible
✅ Ready for deployment and testing

## Warnings (Non-Critical)
The contract has 4 analyzer warnings about potentially unchecked data, which are expected for public-facing functions that accept user input. These do not affect functionality.
