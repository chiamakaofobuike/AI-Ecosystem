# AI Model Licensing Marketplace

A decentralized smart contract platform built on Stacks blockchain that enables AI and machine learning model creators to monetize their work through time-based licensing. The marketplace supports model registration, license purchases, renewals, transfers, and comprehensive revenue tracking with automated payment distribution.

## Overview

This smart contract provides a complete infrastructure for an AI model marketplace where creators can list their models with customizable pricing and licensing periods, while users can purchase time-limited access. The platform handles all financial transactions, including automated commission distribution to the platform and payments to model creators.

## Key Features

### For Model Creators
- Register AI/ML models with complete metadata and technical specifications
- Set custom pricing and license duration periods
- Update model listings and pricing
- Toggle model availability on the marketplace
- Track comprehensive revenue analytics
- Receive automated payments minus platform commission

### For License Holders
- Purchase time-based licenses for AI models
- Renew existing licenses before or after expiration
- Transfer licenses to other users
- Batch check license validity across multiple models
- Access models for the duration of their license period

### Platform Management
- Configurable commission rates (with maximum caps)
- Emergency pause/resume marketplace functionality
- Force disable problematic models
- Emergency fund withdrawal capabilities
- Comprehensive platform-wide statistics tracking

## Economic Model

### Commission Structure
- Default commission rate: 2.5% (250 basis points)
- Maximum commission rate: 10% (1000 basis points)
- Commission calculated on all license purchases and renewals
- Automated distribution between creator and platform

### Pricing Constraints
- Minimum listing price: 1,000 microSTX
- License transfer fee: 50,000 microSTX

### Time-Based Licensing
- Minimum license duration: 144 blocks (approximately 1 day)
- Maximum license duration: 52,560 blocks (approximately 1 year)
- Licenses expire at predetermined block heights

## Technical Specifications

### Model Constraints
- Title: Maximum 64 ASCII characters
- Description: Maximum 256 ASCII characters
- Version string: Maximum 16 ASCII characters
- Content hash: Exactly 64 ASCII characters (for cryptographic verification)
- Maximum model size: 1,000,000,000 bytes (1 GB)
- Accuracy metric: 0-10,000 scale

### Data Storage

The contract utilizes four primary data maps:

**model-registry**: Core model information including creator, pricing, and availability

**active-licenses**: License ownership and expiration tracking

**model-specifications**: Technical metadata including version, hash, size, and accuracy

**revenue-analytics**: Financial tracking per model including total revenue and fees collected

## Core Functions

### Model Registration

```clarity
(register-model 
  model-title 
  model-desc 
  license-cost 
  license-blocks 
  model-version 
  hash-identifier 
  file-bytes 
  accuracy-score)
```

Registers a new AI model with complete metadata and returns a unique model ID.

### License Purchase

```clarity
(buy-license model-id)
```

Purchases a time-limited license for the specified model. Automatically distributes payment between creator and platform.

### License Renewal

```clarity
(renew-license model-id)
```

Extends an existing license by the model's defined duration period.

### License Transfer

```clarity
(transfer-license model-id recipient)
```

Transfers an active license to another principal with a fixed transfer fee.

### Model Management

```clarity
(update-listing model-id new-title new-description new-price)
```

Updates model information and pricing (creator only).

```clarity
(toggle-availability model-id)
```

Enables or disables model purchasing (creator only).

### Batch Operations

```clarity
(batch-check-licenses model-ids)
```

Checks license validity across up to 5 models simultaneously.

## Read-Only Functions

### Information Retrieval
- `get-model-info`: Retrieve model listing details
- `get-license-details`: Check license ownership and expiration
- `get-technical-specs`: Access model specifications
- `get-revenue-data`: View financial analytics
- `get-complete-analytics`: Comprehensive model analytics including average sale value

### Validation Checks
- `check-license-validity`: Verify if a license is currently active
- `verify-access`: Comprehensive access validation for authorization
- `compute-commission`: Calculate platform commission for any amount

### Platform Metrics
- `get-platform-stats`: Retrieve marketplace-wide statistics

## Administrative Functions

Restricted to platform owner only:

- `set-commission-rate`: Modify platform commission (max 10%)
- `toggle-marketplace`: Pause or resume all marketplace activity
- `force-disable-model`: Administratively disable any model
- `emergency-withdraw`: Extract funds from contract in emergency situations

## Error Codes

- `u100`: Unauthorized access
- `u101`: Resource not found
- `u102`: Duplicate entry
- `u103`: Insufficient payment
- `u104`: License expired
- `u105`: Access denied
- `u106`: Invalid parameters
- `u107`: Service unavailable
- `u108`: Payment transfer failed

## Security Features

### Validation Systems
- Comprehensive input validation for all parameters
- Ownership verification for sensitive operations
- License expiration checks
- Duplicate license prevention
- Model existence verification

### Financial Safeguards
- Atomic payment transactions with rollback on failure
- Automated commission calculation and distribution
- Transfer fee collection for secondary market
- Emergency withdrawal capability for platform owner

### Access Controls
- Creator-only functions for model management
- Admin-only functions for platform configuration
- License-based access verification
- Prevention of self-licensing (creators cannot buy their own models)

## Usage Examples

### Registering a Model
A creator registers their sentiment analysis model with a 30-day license period priced at 100,000 microSTX.

### Purchasing a License
A user purchases access to the model, paying 100,000 microSTX. The platform automatically deducts 2,500 microSTX commission and transfers 97,500 microSTX to the creator. The license expires after 4,320 blocks.

### Transferring a License
A user transfers their active license to a colleague, paying a 50,000 microSTX transfer fee to the platform.

## Platform Statistics Tracking

The contract maintains global metrics:
- Total models registered
- Total platform trading volume
- Current commission rate
- Marketplace operational status

## Best Practices

### For Creators
- Set realistic pricing based on model value and market conditions
- Provide accurate technical specifications and content hashes
- Regularly update model descriptions to reflect improvements
- Monitor revenue analytics to optimize pricing strategies

### For License Holders
- Verify license expiration dates before critical usage
- Renew licenses proactively to maintain continuous access
- Use batch checking for managing multiple model licenses
- Consider transfer fees when planning license transfers

### For Platform Administrators
- Monitor commission rates to balance platform sustainability and creator incentives
- Use marketplace pause functionality only for critical issues
- Document all administrative actions for transparency
- Regularly review platform statistics for insights

## Smart Contract Architecture

The contract follows a modular design with clear separation of concerns:

- Validation functions ensure data integrity
- Private helper functions promote code reuse
- Read-only functions provide safe data access
- Public functions handle state mutations with proper authorization
- Administrative functions enable platform governance