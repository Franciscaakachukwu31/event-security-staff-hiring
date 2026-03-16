## Overview

The Event Security Staff Hiring contract addresses common challenges in event security management:

- **Hiring Transparency**: All staff registrations and qualifications are recorded publicly
- **Payment Verification**: Automated payment processing with clear audit trails
- **Attendance Validation**: On-chain proof of attendance and shift completion
- **Dispute Resolution**: Immutable records for resolving payment or performance disputes
- **Performance Tracking**: Historical records of staff reliability and event outcomes

## Core Features

### Staff Management
- Register security personnel with qualifications and certification details
- Track experience levels, specialty skills, and availability status
- Maintain reputation scores based on completed assignments
- Update staff profiles and certification status

### Event Creation & Assignment
- Create event listings with security requirements and compensation details
- Assign qualified staff to specific events and shifts
- Define payment terms, shift duration, and role expectations
- Track event status from planning through completion

### Attendance Verification
- Check-in mechanism for shift start and end times
- Cryptographic proof of attendance recorded on-chain
- Automated validation against scheduled shift times
- Prevention of duplicate or fraudulent check-ins

### Payment Processing
- Secure escrow of event budgets before staff assignments
- Automated payment distribution upon shift completion
- Proportional compensation based on hours worked
- Payment release tied to attendance verification

### Reputation System
- Performance scoring based on punctuality and completion rates
- Violation tracking for misconduct or no-shows
- Historical assignment records for hiring decisions
- Penalty mechanisms for unreliable staff members

## Technical Architecture

Built entirely in Clarity for the Stacks blockchain, the contract uses:

- **Maps**: Store staff profiles, events, assignments, and attendance records
- **Data Variables**: Track contract state, counters, and administrative settings
- **Error Codes**: Comprehensive error handling for all operations
- **Authorization Checks**: Principal-based access control for sensitive operations

## Usage Workflow

1. **Staff Registration**: Security personnel register with their qualifications
2. **Event Creation**: Event organizers create listings with requirements
3. **Assignment**: Staff are assigned to events based on qualifications
4. **Escrow Funding**: Event budgets are deposited to the contract
5. **Attendance**: Staff check in/out at shift start and end times
6. **Payment Release**: Compensation is distributed after verified completion
7. **Reputation Update**: Performance metrics are updated post-event

## Security Considerations

- All financial transactions require proper authorization
- Payments are held in escrow until work verification
- Attendance records cannot be retroactively modified
- Only authorized principals can assign staff or release funds
- Reputation scores protect against gaming or manipulation

## Development

This contract is designed for deployment on Stacks blockchain and tested using the Clarinet development environment.

### Prerequisites
- Clarinet CLI
- Clarity language support

### Testing
Run `clarinet check` to validate contract syntax and logic.

## License

MIT
