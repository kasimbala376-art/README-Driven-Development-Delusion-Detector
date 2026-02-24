# README-Driven-Development-Delusion-Detector

A smart contract system that analyzes repositories where ambitious READMEs promise fully-featured applications, but the actual codebase tells a different story. This project humorously tracks the gap between documentation dreams and implementation reality.

## Overview

The README-Driven-Development-Delusion-Detector is built on the Stacks blockchain using Clarity smart contracts. It provides a decentralized system to track and analyze the disconnect between project documentation and actual implementation progress.

### Core Contracts

1. **coming-soon-badge-age-tracker** - Measures and records how long "WIP - Coming Soon!" badges have been present in GitHub profiles and project READMEs
2. **roadmap-ambition-vs-reality-gap** - Compares ambitious multi-phase roadmaps against actual implementation progress, quantifying the gap between plans and reality

## Features

### Coming Soon Badge Age Tracker
- Records badge creation timestamps
- Tracks duration of "coming soon" status
- Provides historical data on project stagnation
- Enables community visibility into project activity

### Roadmap Ambition vs Reality Gap
- Stores multi-phase roadmap data
- Tracks completion status of each phase
- Calculates ambition-to-reality ratios
- Provides transparency on project progress

## Architecture

The system uses two independent Clarity smart contracts that maintain separate state:

- **Data Storage**: All data is stored on-chain in Clarity maps and variables
- **Access Control**: Contract ownership and administrative functions are protected
- **Transparency**: All metrics are publicly readable on the blockchain
- **Immutability**: Historical records cannot be altered once committed

## Use Cases

1. **Developer Self-Awareness**: Track your own projects and maintain accountability
2. **Community Due Diligence**: Evaluate projects before contributing or investing
3. **Humorous Metrics**: Gamify the gap between ambition and execution
4. **Project Analytics**: Gain insights into common patterns of project development

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- Node.js (v16 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/kasimbala376-art/README-Driven-Development-Delusion-Detector.git

# Navigate to project directory
cd README-Driven-Development-Delusion-Detector

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

## Development

### Project Structure

```
README-Driven-Development-Delusion-Detector/
├── contracts/              # Clarity smart contracts
│   ├── coming-soon-badge-age-tracker.clar
│   └── roadmap-ambition-vs-reality-gap.clar
├── tests/                  # Contract tests
├── settings/              # Network configurations
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml          # Project configuration
└── package.json           # Node dependencies
```

### Testing

Run the test suite:

```bash
clarinet test
```

Check contract syntax:

```bash
clarinet check
```

### Deployment

Deploy to testnet:

```bash
clarinet deploy --testnet
```

Deploy to mainnet:

```bash
clarinet deploy --mainnet
```

## Contract Interactions

### Coming Soon Badge Age Tracker

```clarity
;; Register a new badge
(contract-call? .coming-soon-badge-age-tracker register-badge "project-name" "https://github.com/user/repo")

;; Check badge age
(contract-call? .coming-soon-badge-age-tracker get-badge-age "project-name")

;; Update badge status
(contract-call? .coming-soon-badge-age-tracker mark-badge-removed "project-name")
```

### Roadmap Ambition vs Reality Gap

```clarity
;; Create a new roadmap
(contract-call? .roadmap-ambition-vs-reality-gap create-roadmap "project-name" u5)

;; Update phase completion
(contract-call? .roadmap-ambition-vs-reality-gap complete-phase "project-name" u1)

;; Calculate reality gap
(contract-call? .roadmap-ambition-vs-reality-gap get-reality-gap "project-name")
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Built with [Clarity](https://clarity-lang.org/) on the [Stacks](https://www.stacks.co/) blockchain
- Inspired by the universal struggle between ambitious documentation and actual implementation
- Special thanks to all developers who've ever written "TODO" in their README

## Support

For questions or support, please open an issue on GitHub or reach out to the maintainers.

---

**Note**: This project is intended for educational and humorous purposes. While it provides real metrics, it's meant to foster self-awareness and community engagement rather than criticism.
