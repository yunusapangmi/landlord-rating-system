
## Overview

This system provides an immutable, decentralized solution for storing and accessing landlord ratings, tenant reviews, and rental histories. Tenants can submit verified reviews based on actual rental agreements, while landlords maintain transparent reputation records that cannot be manipulated or deleted.

## Core Features

### Review Management
- Tenants submit detailed reviews including ratings, written feedback, and rental period information
- Each review is permanently stored on-chain with timestamp verification
- Rating scale from 1-5 for multiple categories: maintenance, communication, fairness, property condition

### Rental History Tracking
- Immutable records of rental agreements between landlords and tenants
- Verification of lease periods, addresses, and rental amounts
- Historical data accessible for background checks and reference verification

### Reputation Scoring
- Aggregate ratings calculated from all verified tenant reviews
- Total review count visible for statistical significance
- Category-specific averages for detailed landlord performance metrics

### Verification System
- Only verified rental relationships can generate reviews
- Prevention of duplicate reviews from the same tenant-landlord pair
- Dispute flagging mechanism for contested reviews

## Data Structures

### Landlord Profiles
- Principal address identification
- Aggregate rating scores across all categories
- Total review count and active rental count
- Registration timestamp and verification status

### Reviews
- Unique review ID generation
- Tenant and landlord principal linkage
- Multi-category rating system
- Text review content (up to 500 characters)
- Rental period documentation
- Property address reference

### Rental Records
- Active and historical lease agreements
- Start and end dates
- Monthly rental amounts
- Property addresses
- Deposit information

## Smart Contract Functions

### Public Functions
- `register-landlord` - Initial landlord profile creation
- `create-rental-agreement` - Establish verified rental relationship
- `submit-review` - Tenant review submission after rental period
- `end-rental-agreement` - Mark rental as completed
- `flag-review-dispute` - Contest questionable reviews
- `update-landlord-contact` - Modify contact information

### Read-Only Functions
- `get-landlord-profile` - Retrieve complete landlord data
- `get-review-details` - Access specific review information
- `get-rental-agreement` - View rental contract details
- `get-landlord-average-rating` - Calculate overall rating
- `get-reviews-for-landlord` - List all reviews for a landlord
- `check-tenant-can-review` - Verify review eligibility
- `get-total-reviews-count` - System-wide review statistics

## Security Features

- Immutable review storage preventing data manipulation
- Verification requirements preventing fraudulent reviews
- Time-based validation ensuring reviews post-rental
- Principal-based authentication for all transactions
- Duplicate review prevention mechanisms

## Use Cases

1. **Prospective Tenants**: Research landlord reputation before signing leases
2. **Property Managers**: Demonstrate track record to attract quality tenants
3. **Legal References**: Provide verified rental history for court proceedings
4. **Housing Advocates**: Identify problematic landlords through pattern analysis
5. **Credit Applications**: Supply verified rental payment history

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Contract Size**: ~200+ lines
- **Data Storage**: On-chain maps and variables
- **Testing**: Clarinet test suite included

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment
- Basic understanding of Clarity smart contracts

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet integrate
```

## Project Structure

```
landlord-rating-system/
├── contracts/
│   └── landlord-rating.clar
├── tests/
│   └── landlord-rating_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License - Open source for housing market transparency
