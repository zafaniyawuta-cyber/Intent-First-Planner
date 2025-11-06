## Overview

This PR introduces the core smart contract functionality for the Intent-First-Planner system, a blockchain-based task management platform that helps users improve their time estimation skills and maintain focus on their stated goals.

## Changes

### New Contracts

#### 1. **effort-calibrator.clar** (298 lines)

A comprehensive task tracking and effort calibration system that learns from user behavior to improve time estimation accuracy.

**Key Features:**
- Task lifecycle management (create, start, complete, cancel)
- Effort level tracking (1-10 scale)
- Actual duration recording
- Accuracy score calculation
- Historical effort-to-duration mapping
- Per-user calibration statistics

**Public Functions:**
- `create-task` - Create tasks with perceived effort levels
- `start-task` - Begin working on a task
- `complete-task` - Record actual completion time
- `cancel-task` - Cancel pending or in-progress tasks

**Read-Only Functions:**
- `get-task` - Retrieve task details
- `get-user-stats` - View user calibration statistics
- `get-effort-history` - Access historical effort data
- `get-predicted-duration` - Get estimated duration based on past performance
- `get-accuracy-score` - Check user's estimation accuracy

#### 2. **intent-guardrails.clar** (396 lines)

An intent management system that helps users define goals and identify tasks that drift from their stated intentions.

**Key Features:**
- Intent creation with priorities and categories
- Task association with intents
- Drift detection and flagging
- Alignment score tracking
- Intent activation/deactivation
- Comprehensive user statistics

**Public Functions:**
- `create-intent` - Define new intentions with priorities
- `add-task` - Associate tasks with intents
- `flag-task` - Mark tasks that drift from intent
- `unflag-task` - Remove drift flags
- `deactivate-intent` / `reactivate-intent` - Manage intent lifecycle

**Read-Only Functions:**
- `get-intent` - Retrieve intent details
- `get-task` - Access task information
- `get-intent-alignment` - View alignment scores
- `get-user-stats` - Check user statistics
- `get-intent-task-count` - Count tasks per intent

## Technical Details

**Language:** Clarity  
**Total Lines:** 694 lines of production code  
**Data Structures:**
- Maps for efficient data storage and retrieval
- Optional types for nullable fields
- Principal-based access control

**Design Principles:**
- No cross-contract calls (standalone contracts)
- No trait usage (simple, focused functionality)
- Clean separation of concerns
- Comprehensive error handling
- Gas-efficient operations

## Benefits

1. **Improved Time Management**: Learn from past estimations to make better predictions
2. **Goal Alignment**: Ensure daily tasks support long-term objectives
3. **Data Ownership**: All data stored on blockchain under user control
4. **Transparency**: Immutable record of tasks and intentions
5. **Privacy**: No central authority accessing user data

## Testing

Both contracts have been validated using `clarinet check` and pass all syntax checks. The contracts are ready for comprehensive unit testing.

## Contract Specifications

### effort-calibrator.clar
- **Error Codes**: u100-u106
- **Effort Range**: 1-10
- **Task Statuses**: Pending, In Progress, Completed, Cancelled
- **Key Metrics**: Accuracy scores, average durations, completion rates

### intent-guardrails.clar
- **Error Codes**: u200-u206
- **Priority Levels**: Low, Medium, High, Critical (1-4)
- **Alignment Scores**: 0-100 scale
- **Key Metrics**: Intent alignment, flag rates, active intents

## Configuration

Both contracts are configured in `Clarinet.toml` and ready for deployment to:
- Devnet (local development)
- Testnet (staging)
- Mainnet (production)

## Future Enhancements

- Analytics dashboard integration
- Cross-contract insights (optional future upgrade)
- Advanced prediction algorithms
- Team collaboration features
- Export functionality

## Notes

- Contracts follow Clarity best practices
- All functions include proper authorization checks
- Comprehensive error handling throughout
- Optimized for gas efficiency
- Well-documented with inline comments
