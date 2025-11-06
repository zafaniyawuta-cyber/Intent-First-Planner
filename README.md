# Intent-First-Planner

A decentralized daily planner system built on the Stacks blockchain using Clarity smart contracts. This project schedules tasks based on intent and effort, helping users plan their day more effectively by understanding the relationship between perceived effort and actual completion time.

## Overview

Intent-First-Planner is a blockchain-based task management system that focuses on two key aspects:
- **Intent Alignment**: Ensures tasks stay aligned with your stated goals and intentions
- **Effort Calibration**: Learns from your experiences to better predict task completion times

## Core Features

### Effort Calibrator
The effort-calibrator contract provides functionality to:
- Track perceived effort levels for tasks
- Record actual completion times
- Build a personal calibration profile
- Improve time estimation accuracy over time
- Analyze patterns between effort perception and reality

### Intent Guardrails
The intent-guardrails contract helps users:
- Define clear intents for their planning sessions
- Flag tasks that drift from stated intentions
- Maintain focus on high-priority goals
- Track intent adherence metrics
- Review historical intent alignment

## Smart Contracts

This project consists of two main Clarity smart contracts:

1. **effort-calibrator.clar**: Manages effort tracking and learning mechanisms
2. **intent-guardrails.clar**: Handles intent definition and drift detection

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet with Vitest

## Project Structure

```
Intent-First-Planner/
├── contracts/          # Clarity smart contracts
├── tests/              # Contract tests
├── settings/           # Network configurations
├── Clarinet.toml       # Project configuration
└── package.json        # Dependencies
```

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm (for testing)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Intent-First-Planner
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Development

Create new contracts:
```bash
clarinet contract new <contract-name>
```

Check contracts for errors:
```bash
clarinet check
```

## Use Cases

- **Personal Productivity**: Track and improve your task estimation skills
- **Team Planning**: Share calibration insights across team members
- **Goal Tracking**: Ensure daily tasks align with long-term objectives
- **Time Management**: Build accurate models of your work patterns

## How It Works

1. **Set Your Intent**: Define what you want to accomplish
2. **Add Tasks**: Create tasks with perceived effort levels
3. **Track Progress**: Log actual completion times
4. **Learn & Improve**: System learns from your patterns
5. **Stay Aligned**: Get alerts when drifting from intent

## Benefits

- **Better Time Estimates**: Learn from historical data
- **Goal Alignment**: Stay focused on what matters
- **Transparent Records**: Immutable blockchain storage
- **Privacy**: Your data, your control
- **Decentralized**: No central authority or single point of failure

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

This project is open source and available under the MIT License.

## Contact

For questions or support, please open an issue in the repository.

## Roadmap

- [ ] Additional analytics features
- [ ] Integration with calendar systems
- [ ] Mobile interface
- [ ] Team collaboration features
- [ ] Advanced visualization tools
