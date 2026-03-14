
## Overview

This smart contract enables a peer-to-peer marketplace where event organizers can post security job opportunities and hire security professionals based on their accumulated reputation tokens. Security staff earn reputation through successful job completions, verified by event organizers, creating a trustworthy ecosystem.

## Core Features

### Security Staff Registration
- Register as security personnel with profile information
- Track verification status and accumulated reputation tokens
- Maintain transparent work history on-chain

### Reputation Token System
- Earn reputation tokens through completed jobs
- Lose reputation tokens for poor performance or violations
- Transparent scoring mechanism visible to all users
- Minimum reputation thresholds for job eligibility

### Job Posting & Hiring
- Event organizers post security job opportunities
- Define requirements including minimum reputation scores
- Set compensation and duration
- Track job status from posting to completion

### Payment Escrow
- Secure STX token payments in smart contract escrow
- Automatic release upon job completion and verification
- Dispute resolution mechanism
- Withdrawal system for earned payments

### Performance Verification
- Job completion confirmation by event organizers
- Reputation adjustment based on performance
- Historical record of all completed jobs
- Rating and feedback system

## Contract Architecture

The contract manages:
- Security staff profiles with reputation scores
- Job listings with requirements and status
- Escrow payments and disbursements
- Reputation token distribution and adjustments
- Verification and dispute mechanisms

## Usage

### For Security Staff
1. Register with personal details and qualifications
2. Build reputation by completing jobs successfully
3. Apply for jobs matching your reputation level
4. Receive payments automatically upon completion
5. Maintain good standing through quality service

### For Event Organizers
1. Post security job requirements
2. Specify minimum reputation threshold
3. Fund escrow with STX tokens
4. Review and hire qualified security staff
5. Verify completion and release payment

## Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token Standard**: STX for payments, custom reputation tokens
- **Storage**: On-chain data structures for all critical information

## Security Considerations

- Immutable job records prevent tampering
- Escrow system protects both parties
- Reputation system incentivizes honest behavior
- Multi-signature verification for disputes
- Time-based job expiration mechanisms

## Development

Built with Clarinet for Stacks blockchain development.

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Testing
```bash
clarinet check
clarinet test
```

## License

MIT
