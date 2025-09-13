# Eduvia Smart Contract

A decentralized scholarship funding platform built on the Stacks blockchain that connects donors with students, enabling transparent and automated scholarship distribution.

## Overview

Eduvia is a smart contract written in Clarity that facilitates peer-to-peer scholarship funding. Donors can create scholarships for specific students, and students can claim their allocated funds directly from the blockchain. The platform charges a small operational fee to maintain the service.

## Features

### Core Functionality
- **Create Scholarships**: Donors can fund scholarships for specific students with motivational messages
- **Automatic Fee Calculation**: Built-in operational fee system (default 2%)
- **Direct Disbursement**: Students can claim their scholarship funds directly
- **Batch Processing**: Support for disbursing multiple scholarships at once
- **Comprehensive Tracking**: Track donations, receipts, and scholarship history

### Administrative Controls
- **Fee Management**: Adjustable operational fee rates (max 10%)
- **Operations Control**: Ability to suspend/resume platform operations
- **Fee Withdrawal**: Collect accumulated operational fees
- **Emergency Functions**: Emergency fund withdrawal capabilities

## Contract Architecture

### Data Structures

#### Scholarships Map
Stores individual scholarship details:
```clarity
{
  donor: principal,           // Address of the donor
  student: principal,         // Address of the recipient student
  donation-amount: uint,      // Total donation amount in STX
  motivation-note: string,    // Message from donor (max 280 characters)
  creation-time: uint,        // Block height when created
  disbursed: bool            // Whether funds have been claimed
}
```

#### Statistics Tracking
- `student-scholarship-count`: Number of scholarships received per student
- `student-total-received`: Total STX received by each student
- `donor-total-contributed`: Total STX contributed by each donor

### Constants and Error Codes

| Error Code | Description |
|------------|-------------|
| `u300` | Administrator-only function |
| `u301` | Invalid donation amount |
| `u302` | Insufficient wallet balance |
| `u303` | Scholarship not found |
| `u304` | Already disbursed |
| `u305` | Unauthorized access |
| `u306` | Fund operations suspended |
| `u307` | Cannot donate to yourself |
| `u308` | Fee rate too high (>10%) |
| `u309` | No fees to withdraw |
| `u310` | No funds available |

## Public Functions

### For Donors

#### `create-scholarship`
```clarity
(create-scholarship (student principal) (donation-amount uint) (motivation-note (string-ascii 280)))
```
Creates a new scholarship for a specified student.

**Parameters:**
- `student`: The recipient's wallet address
- `donation-amount`: Amount in STX (must be > 0)
- `motivation-note`: Personal message (max 280 characters)

**Returns:** Scholarship ID on success

**Requirements:**
- Donor must have sufficient STX balance
- Fund operations must be active
- Cannot donate to yourself

### For Students

#### `disburse-scholarship`
```clarity
(disburse-scholarship (scholarship-id uint))
```
Allows a student to claim their scholarship funds.

**Parameters:**
- `scholarship-id`: The ID of the scholarship to claim

**Returns:** Amount disbursed on success

**Requirements:**
- Only the designated student can claim
- Scholarship must not be already disbursed

#### `batch-disburse-scholarships`
```clarity
(batch-disburse-scholarships (scholarship-ids (list 50 uint)))
```
Claim multiple scholarships in a single transaction (max 50).

### For Administrators

#### `adjust-operational-fee-rate`
```clarity
(adjust-operational-fee-rate (new-fee-rate uint))
```
Adjusts the operational fee rate (in basis points).

**Example:** `u200` = 2%, `u500` = 5%

#### `withdraw-operational-fees`
```clarity
(withdraw-operational-fees)
```
Withdraws accumulated operational fees to administrator wallet.

#### `suspend-fund-operations` / `resume-fund-operations`
```clarity
(suspend-fund-operations)
(resume-fund-operations)
```
Emergency controls to halt or resume scholarship creation.

#### `emergency-fund-withdrawal`
```clarity
(emergency-fund-withdrawal)
```
Emergency function to withdraw all contract funds to administrator.

## Read-Only Functions

### Query Functions
- `get-scholarship-details`: Get full scholarship information
- `get-student-scholarship-count`: Number of scholarships for a student
- `get-student-total-received`: Total STX received by student
- `get-donor-total-contributed`: Total STX donated by donor
- `get-operational-fee-rate`: Current fee rate
- `get-total-scholarships-created`: Total platform scholarships
- `get-total-operational-fees`: Accumulated fees
- `is-fund-operational`: Platform operational status
- `get-fund-balance`: Total contract balance

## Usage Examples

### Creating a Scholarship
```clarity
;; Donate 1000 STX to student with motivational message
(contract-call? .scholarfund create-scholarship 
  'ST1STUDENT123... 
  u1000000000  ;; 1000 STX in microSTX
  "Keep pursuing your dreams in computer science!")
```

### Claiming a Scholarship
```clarity
;; Student claims scholarship ID 5
(contract-call? .scholarfund disburse-scholarship u5)
```

### Batch Claiming
```clarity
;; Claim multiple scholarships at once
(contract-call? .scholarfund batch-disburse-scholarships 
  (list u1 u3 u7 u12))
```

## Fee Structure

The platform operates on a fee-based model:

- **Default Fee Rate**: 2% (200 basis points)
- **Fee Range**: 0% - 10% maximum
- **Fee Calculation**: Deducted from donation amount
- **Student Receives**: Donation amount minus operational fee

### Example Fee Calculation
For a 1000 STX donation with 2% fee:
- Operational Fee: 20 STX
- Student Receives: 980 STX

## Security Features

1. **Access Control**: Administrator-only functions protected
2. **Input Validation**: All parameters validated before execution
3. **Balance Checks**: Ensures sufficient funds before transfers
4. **Duplicate Prevention**: Prevents double-disbursement
5. **Self-Donation Block**: Prevents donating to yourself
6. **Emergency Controls**: Platform can be suspended if needed

## Events and Logging

The contract emits events for major actions:

### Scholarship Created
```clarity
{
  event: "scholarship-created",
  scholarship-id: uint,
  donor: principal,
  student: principal,
  donation-amount: uint,
  student-allocation: uint,
  operational-fee: uint,
  motivation-note: string
}
```

### Scholarship Disbursed
```clarity
{
  event: "scholarship-disbursed",
  scholarship-id: uint,
  student: principal,
  amount: uint
}
```

## Deployment Considerations

1. **Administrator Setup**: The deploying address becomes the fund administrator
2. **Initial Configuration**: Default 2% operational fee rate
3. **Operational Status**: Fund starts in operational mode
4. **Gas Costs**: Consider transaction fees for both donors and students

## Integration Guidelines

### For Frontend Applications
1. Use read-only functions to display scholarship data
2. Implement proper error handling for all error codes
3. Show fee calculations transparently to users
4. Provide batch operation interfaces for students with multiple scholarships

### For Third-Party Platforms
1. Query student statistics for verification purposes
2. Monitor contract events for real-time updates
3. Implement proper wallet integration for STX transfers

## Contributing

This smart contract can be extended with additional features:
- Multi-token support beyond STX
- Milestone-based scholarship releases
- Scholarship matching algorithms
- Integration with educational institution verification