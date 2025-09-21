# InfluencerAuth

An address reputation system smart contract for social media influencer authenticity scoring on the Stacks blockchain.

## Description

InfluencerAuth is a comprehensive smart contract system that manages influencer reputation scores, verification status, and authenticity metrics for social media influencers. It provides a decentralized way to track and verify influencer credibility through endorsements, penalties, and platform verification.

## Features

- **Influencer Registration**: Create profiles with platform handles and reputation tracking
- **Reputation Scoring**: Dynamic scoring system (0-100) with endorsements and penalties
- **Verification System**: Multi-level verification for influencers and platform presence
- **Endorsement System**: Weighted endorsements from community members
- **Penalty Management**: Authorized penalty issuance for misconduct
- **Platform Integration**: Support for multiple social media platform verification
- **Decentralized Authority**: Contract owner and authorized verifier system

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Contract Constants

- Minimum Reputation Score: 0
- Maximum Reputation Score: 100
- Initial Reputation Score: 50
- Verification Bonus: 10 points
- Endorsement Weight Range: 1-5
- Penalty Range: 1-20 points

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development tool
- Node.js (for testing)
- Stacks CLI

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InfluencerAuth
```

2. Navigate to the contract directory:
```bash
cd InfluencerAuth_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Register as an Influencer

```clarity
(contract-call? .InfluencerAuth register-influencer
  (list
    { platform: "twitter", handle: "myhandle" }
    { platform: "instagram", handle: "myinstagram" }
  )
)
```

### Endorse an Influencer

```clarity
(contract-call? .InfluencerAuth endorse-influencer
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u5
  u"Great content creator, very authentic"
)
```

### Verify an Influencer (Owner Only)

```clarity
(contract-call? .InfluencerAuth verify-influencer
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

### Check Reputation Score

```clarity
(contract-call? .InfluencerAuth get-reputation-score
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

## Contract Functions

### Public Functions

#### `register-influencer`
Registers a new influencer profile with platform handles.
- **Parameters**: `platform-handles` (list of platform/handle pairs)
- **Returns**: `(response bool uint)`
- **Access**: Any user (once per address)

#### `update-platform-handles`
Updates the platform handles for an existing influencer.
- **Parameters**: `platform-handles` (list of platform/handle pairs)
- **Returns**: `(response bool uint)`
- **Access**: Profile owner only

#### `verify-influencer`
Verifies an influencer and adds verification bonus to reputation.
- **Parameters**: `influencer` (principal)
- **Returns**: `(response bool uint)`
- **Access**: Contract owner or authorized verifiers

#### `endorse-influencer`
Provides a weighted endorsement for an influencer.
- **Parameters**: `influencer` (principal), `weight` (uint 1-5), `comment` (string)
- **Returns**: `(response bool uint)`
- **Access**: Any user (cannot self-endorse)

#### `issue-penalty`
Issues a penalty to an influencer for misconduct.
- **Parameters**: `influencer` (principal), `reason` (string), `score-deduction` (uint 1-20)
- **Returns**: `(response uint uint)`
- **Access**: Contract owner or authorized verifiers

#### `verify-platform-presence`
Verifies an influencer's presence on a specific platform.
- **Parameters**: `influencer` (principal), `platform` (string), `verification-data` (string)
- **Returns**: `(response bool uint)`
- **Access**: Contract owner or authorized verifiers

### Read-Only Functions

#### `get-influencer-profile`
Retrieves complete influencer profile data.
- **Parameters**: `address` (principal)
- **Returns**: `(optional profile-data)`

#### `get-reputation-score`
Gets the current reputation score for an influencer.
- **Parameters**: `address` (principal)
- **Returns**: `(optional uint)`

#### `is-verified`
Checks if an influencer is verified.
- **Parameters**: `address` (principal)
- **Returns**: `bool`

#### `get-endorsement`
Retrieves endorsement details between two parties.
- **Parameters**: `endorser` (principal), `influencer` (principal)
- **Returns**: `(optional endorsement-data)`

#### `get-penalty`
Retrieves penalty details for a specific penalty ID.
- **Parameters**: `influencer` (principal), `penalty-id` (uint)
- **Returns**: `(optional penalty-data)`

#### `get-platform-verification`
Gets platform verification status and data.
- **Parameters**: `influencer` (principal), `platform` (string)
- **Returns**: `(optional verification-data)`

#### `get-total-influencers`
Returns the total number of registered influencers.
- **Returns**: `uint`

#### `get-contract-owner`
Returns the current contract owner.
- **Returns**: `principal`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Setup

1. Verify the contract deployment
2. Set up authorized verifiers if needed
3. Test basic functions with small transactions
4. Monitor contract performance and gas usage

## Data Structures

### Influencer Profile
```clarity
{
  reputation-score: uint,
  verification-status: bool,
  verification-date: (optional uint),
  total-endorsements: uint,
  total-penalties: uint,
  platform-handles: (list 5 { platform: (string-ascii 20), handle: (string-ascii 50) }),
  created-at: uint,
  last-updated: uint
}
```

### Endorsement
```clarity
{
  weight: uint,
  timestamp: uint,
  comment: (string-utf8 256)
}
```

### Penalty
```clarity
{
  reason: (string-utf8 256),
  score-deduction: uint,
  issued-by: principal,
  timestamp: uint
}
```

## Security Considerations

### Access Control
- Only contract owner can verify influencers and issue penalties by default
- Influencers can only update their own platform handles
- Self-endorsement is prevented
- Authorization checks on all critical functions

### Input Validation
- Reputation scores bounded between 0-100
- Endorsement weights limited to 1-5
- Penalty deductions limited to 1-20 points
- Platform handles limited to 5 per influencer
- String length limits enforced

### Economic Security
- Verification fee mechanism in place (currently 1 STX)
- Reputation changes are gradual and weighted
- Penalty system prevents score manipulation
- Endorsement system requires community participation

### Data Integrity
- Immutable penalty and endorsement records
- Timestamp tracking for all actions
- Profile existence checks before operations
- Prevention of duplicate verifications

## Error Codes

- `ERR-NOT-AUTHORIZED (100)`: Caller not authorized for this operation
- `ERR-INVALID-SCORE (101)`: Score value outside valid range
- `ERR-ALREADY-VERIFIED (102)`: Influencer already verified
- `ERR-NOT-VERIFIED (103)`: Influencer not verified
- `ERR-INVALID-PLATFORM (104)`: Invalid platform specified
- `ERR-PROFILE-NOT-FOUND (105)`: Influencer profile does not exist
- `ERR-INVALID-PENALTY (106)`: Penalty value outside valid range

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is open source. Please refer to the license file for details.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.