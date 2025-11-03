## Overview

This pull request introduces two core smart contracts that implement a decentralized narrative immunity system on the Stacks blockchain. The system provides plot armor allocation through foreshadowing injection and coincidence orchestration mechanisms.

## Changes

### New Contracts

#### 1. Foreshadowing Injector (`foreshadowing-injector.clar`)

A 228-line Clarity contract that manages narrative foreshadowing events, allowing users to inject clues that justify future successes.

**Key Features:**
- Credit-based system for foreshadowing allocation
- Event tracking with timestamps and expiry periods
- Plausibility scoring (1-1000 scale)
- Outcome validation with rewards
- User foreshadowing history management

**Public Functions:**
- `allocate-credits` - Owner assigns credits to users
- `inject-foreshadowing` - Create foreshadowing events with clues
- `validate-outcome` - Confirm foreshadowing paid off (earns rewards)
- `cancel-foreshadowing` - Remove unvalidated foreshadowing
- `update-base-credit-cost` - Adjust system economics
- `update-validation-reward` - Modify reward amounts

**Read-Only Functions:**
- `get-user-credits` - Query credit balance
- `get-foreshadowing-details` - Retrieve event information
- `get-user-foreshadowing` - List user's active foreshadowing
- `get-active-count` - Count active foreshadowing events
- `calculate-foreshadowing-cost` - Preview costs

#### 2. Unlikely Convenience Orchestrator (`unlikely-convenience-orchestrator.clar`)

A 275-line Clarity contract that orchestrates serendipitous events to resolve blockers with proper timing and probability constraints.

**Key Features:**
- Blocker registry with severity levels
- Convenience event orchestration with timing windows
- Probability-based believability scoring (100-1000)
- Urgency multipliers for last-minute timing
- Resolution tracking and reward system

**Public Functions:**
- `allocate-convenience-credits` - Owner distributes credits
- `register-blocker` - Log obstacles needing resolution
- `orchestrate-convenience` - Trigger convenient coincidences
- `resolve-blocker` - Mark blocker as resolved
- `update-base-convenience-cost` - Adjust pricing
- `update-resolution-reward` - Modify reward structure
- `update-probability-bounds` - Set plausibility constraints

**Read-Only Functions:**
- `get-user-convenience-credits` - Check credit balance
- `get-convenience-details` - Retrieve event data
- `get-blocker-details` - Query blocker information
- `get-convenience-history` - View past orchestrations
- `get-user-blockers` - List user's blockers
- `calculate-cost` - Estimate convenience costs
- `get-probability-bounds` - Check valid score ranges

## Technical Implementation

### Data Structures

Both contracts utilize efficient Clarity data structures:
- **Maps** for user balances, event tracking, and registries
- **Variables** for system-wide parameters and counters
- **Lists** (max 50 items) for user event histories

### Security Features

- Owner-only administrative functions with `err-owner-only` checks
- Credit balance validations prevent resource exhaustion
- Authorization checks ensure users only modify their own data
- Expiry and timing validations prevent manipulation
- Plausibility constraints maintain narrative coherence

### Cost Calculation

**Foreshadowing Injector:**
```clarity
cost = base_cost + (duration / 7) * (plausibility / 100)
```

**Convenience Orchestrator:**
```clarity
cost = base_cost + urgency_multiplier * (probability / 100)
urgency_multiplier = 3 (≤1 day), 2 (≤5 days), 1 (>5 days)
```

## Testing

Both contracts pass `clarinet check` validation with only standard unchecked data warnings (acceptable for user input functions).

**Validation Results:**
```
✔ 2 contracts checked
! 14 warnings detected (unchecked data - expected)
```

## Configuration

The contracts are properly registered in `Clarinet.toml` with correct paths and dependencies.

## Future Enhancements

Potential improvements for future iterations:
- Integration between contracts for cross-contract event correlation
- Enhanced analytics for foreshadowing effectiveness
- Configurable plausibility algorithms
- NFT-based plot armor tokens
- Reputation system for frequent users

## Deployment Notes

- Contracts are independent (no cross-contract calls)
- No external dependencies or traits required
- Ready for devnet, testnet, or mainnet deployment
- Initial owner is set to deployer (`tx-sender`)

## Documentation

Comprehensive README.md included with:
- System architecture overview
- Feature descriptions
- Usage examples
- Installation and deployment instructions
- Security considerations
- Contributing guidelines
