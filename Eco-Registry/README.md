# Waste Reduction Incentives Smart Contract

A comprehensive Clarity smart contract system for tracking waste reduction activities and rewarding participants with STX tokens. This contract incentivizes proper waste disposal and recycling by providing category-based rewards for verified waste reports.

## Overview

The Waste Reduction Incentives Smart Contract is designed to encourage environmental responsibility by providing monetary incentives for proper waste disposal and recycling. Users can submit waste reports categorized by type, have them verified by authorized validators, and claim STX token rewards based on the weight and category of waste processed.

## Features

- **User Registration System**: Simple registration process for waste reporters
- **Categorized Waste Tracking**: Support for 5 different waste categories with varying reward multipliers
- **Verification System**: Authorized verifiers validate waste reports before rewards can be claimed
- **Flexible Reward Structure**: Configurable multipliers for different waste categories
- **Reward Pool Management**: Centralized reward pool with donation capabilities
- **Comprehensive Analytics**: Track total waste processed, rewards distributed, and user statistics
- **Security Controls**: Owner-only administrative functions with emergency withdraw capabilities

## Waste Categories

| Category | ID | Default Multiplier | Description |
|----------|----|--------------------|-------------|
| Organic | 1 | 1.5x | Food waste, yard trimmings, biodegradable materials |
| Plastic | 2 | 2.0x | Plastic bottles, containers, packaging |
| Paper | 3 | 1.2x | Newspapers, cardboard, office paper |
| Electronic | 4 | 3.0x | E-waste, batteries, electronic devices |
| Metal | 5 | 1.8x | Aluminum cans, steel, copper |

## Installation and Deployment

### Prerequisites
- Clarinet CLI tool installed
- Access to a Stacks testnet or mainnet node
- STX tokens for deployment and testing

### Deployment Steps

1. Clone or download the contract file
2. Test the contract using Clarinet:
   ```bash
   clarinet check
   clarinet test
   ```
3. Deploy to testnet:
   ```bash
   clarinet deploy --testnet
   ```
4. Initialize the contract:
   ```clarity
   (contract-call? .waste-reduction-incentives initialize-contract)
   ```

## Usage Guide

### For Users

#### 1. Register as a User
```clarity
(contract-call? .waste-reduction-incentives register-user)
```

#### 2. Submit a Waste Report
```clarity
(contract-call? .waste-reduction-incentives submit-waste-report u2 u5000)
;; Parameters: category (u2 = plastic), weight in grams (5000g = 5kg)
```

#### 3. Check Report Status
```clarity
(contract-call? .waste-reduction-incentives get-waste-report u1)
;; Parameter: report-id
```

#### 4. Claim Rewards (after verification)
```clarity
(contract-call? .waste-reduction-incentives claim-reward u1)
;; Parameter: report-id
```

### For Verifiers

#### Verify a Waste Report
```clarity
(contract-call? .waste-reduction-incentives verify-waste-report u1)
;; Parameter: report-id
```

### For Contract Owner

#### Add Authorized Verifier
```clarity
(contract-call? .waste-reduction-incentives add-verifier 'SP1234567890ABCDEF...)
```

#### Set Category Multiplier
```clarity
(contract-call? .waste-reduction-incentives set-category-multiplier u1 u200)
;; Parameters: category (u1 = organic), multiplier (u200 = 2.0x)
```

#### Add Funds to Reward Pool
```clarity
(contract-call? .waste-reduction-incentives add-to-reward-pool u1000000)
;; Parameter: amount in microSTX
```

## API Reference

### Public Functions

#### User Management
- `register-user()` - Register a new user in the system
- `submit-waste-report(category, weight-grams)` - Submit a waste disposal report
- `claim-reward(report-id)` - Claim rewards for a verified report

#### Verification
- `verify-waste-report(report-id)` - Verify a submitted waste report (verifiers only)

#### Financial
- `add-to-reward-pool(amount)` - Add STX tokens to the reward pool

#### Administrative (Owner Only)
- `initialize-contract()` - Set up initial category multipliers
- `set-category-multiplier(category, multiplier)` - Update reward multipliers
- `add-verifier(verifier)` - Authorize a new verifier
- `remove-verifier(verifier)` - Remove verifier authorization
- `set-contract-status(active)` - Enable/disable contract functionality
- `emergency-withdraw(amount)` - Withdraw funds from reward pool

### Read-Only Functions

#### User Information
- `get-user-profile(user)` - Retrieve user statistics and status
- `get-user-unclaimed-rewards(user)` - Check unclaimed reward amount
- `can-claim-reward(user, report-id)` - Check if user can claim specific reward

#### Report Information
- `get-waste-report(report-id)` - Get detailed report information
- `calculate-potential-reward(category, weight-grams)` - Calculate reward before submission

#### System Information
- `get-contract-stats()` - Get overall contract statistics
- `get-category-multiplier(category)` - Get current category multiplier
- `is-authorized-verifier(verifier)` - Check verifier authorization status

## Contract Structure

### Data Variables
- `contract-active`: Boolean flag for contract status
- `total-rewards-distributed`: Cumulative rewards paid out
- `total-waste-processed`: Total weight of waste processed
- `reward-pool`: Available STX tokens for rewards
- `next-report-id`: Incremental ID for waste reports

### Data Maps
- `user-profiles`: User registration and statistics
- `waste-reports`: Individual waste disposal reports
- `category-multipliers`: Reward multipliers by waste category
- `authorized-verifiers`: List of authorized report validators

### Constants
- Base reward: 10 microSTX per gram
- Minimum waste weight: 100 grams
- Maximum waste weight: 100,000 grams (100kg)
- Error codes: 100-112 for various validation failures

## Reward Calculation

Rewards are calculated using the formula:
```
reward = (weight_in_grams × base_reward_per_gram × category_multiplier) / 100
```

Example:
- 5kg (5000g) of plastic waste
- Base reward: 10 microSTX/gram
- Plastic multiplier: 2.0x (200)
- Calculation: (5000 × 10 × 200) / 100 = 100,000 microSTX (0.1 STX)

### Validation Checks
- Weight limits prevent abuse (100g - 100kg range)
- Category validation ensures proper waste classification
- Duplicate prevention for registrations and reward claims
- Sufficient balance checks before reward distribution

### Error Handling
Comprehensive error codes for debugging and user feedback:
- ERR_OWNER_ONLY (100): Administrative function access denied
- ERR_NOT_FOUND (101): Requested resource doesn't exist
- ERR_ALREADY_EXISTS (102): Duplicate registration or claim attempt
- ERR_INSUFFICIENT_BALANCE (104): Reward pool lacks sufficient funds
- ERR_UNAUTHORIZED (107): Access denied for user action

## Contributing

When contributing to this contract:
1. Maintain comprehensive error handling
2. Add appropriate assertions for input validation
3. Update documentation for new features
4. Include test cases for new functionality
5. Follow Clarity best practices for gas optimization