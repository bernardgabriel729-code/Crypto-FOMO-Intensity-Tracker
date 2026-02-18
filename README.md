# Crypto FOMO Intensity Tracker

A blockchain-based system for real-time monitoring of portfolio performance and investment analysis using Stacks blockchain and Clarity smart contracts.

## Overview

The Crypto FOMO Intensity Tracker is a decentralized application that provides insights into portfolio performance tracking and retrospective investment analysis. The system consists of two main smart contracts that work independently to provide comprehensive portfolio analytics.

## Features

### Retrospective Genius Simulator
- Tracks historical investment opportunities
- Calculates potential returns based on market data
- Records user predictions and actual outcomes
- Provides performance metrics and analytics
- Supports multiple asset tracking
- Time-based analysis of investment decisions

### Bear Market Cope Generator
- Monitors portfolio performance during market downturns
- Generates rationalization metrics for holding strategies
- Tracks unrealized losses and recovery patterns
- Provides psychological support metrics
- Records DCA (Dollar Cost Averaging) strategies
- Analyzes long-term holding performance

## Architecture

### Smart Contracts

1. **retrospective-genius-simulator.clar**
   - Manages historical investment tracking
   - Stores opportunity data and outcomes
   - Calculates hindsight performance metrics
   - Provides query functions for analysis

2. **bear-market-cope-generator.clar**
   - Tracks portfolio performance metrics
   - Manages holding period data
   - Generates coping mechanism insights
   - Provides market sentiment analysis

### Data Structures

The contracts utilize Clarity's native data types:
- Maps for efficient data storage and retrieval
- Uint for numerical calculations
- Principal for user identification
- Optional types for safe data handling

## Technical Details

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Version**: Clarity 2

### Prerequisites
- Clarinet CLI
- Stacks Wallet
- Node.js (for testing)

## Installation

```bash
# Clone the repository
git clone https://github.com/bernardgabriel729-code/Crypto-FOMO-Intensity-Tracker.git

# Navigate to project directory
cd Crypto-FOMO-Intensity-Tracker

# Install dependencies
npm install

# Check contracts
clarinet check
```

## Usage

### Contract Deployment

```bash
# Test contracts locally
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

### Interacting with Contracts

#### Retrospective Genius Simulator
```clarity
;; Record an investment opportunity
(contract-call? .retrospective-genius-simulator record-opportunity 
  asset-id 
  entry-price 
  target-price)

;; Get performance metrics
(contract-call? .retrospective-genius-simulator get-performance user-principal)
```

#### Bear Market Cope Generator
```clarity
;; Record portfolio entry
(contract-call? .bear-market-cope-generator track-position 
  asset-id 
  entry-price 
  quantity)

;; Get coping metrics
(contract-call? .bear-market-cope-generator get-cope-metrics user-principal)
```

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test tests/retrospective-genius-simulator.test.ts
```

## Security Considerations

- All functions include proper authorization checks
- No cross-contract calls to minimize attack surface
- Input validation on all public functions
- Safe arithmetic operations using Clarity built-ins
- Principal-based access control

## Development

### Project Structure
```
Crypto-FOMO-Intensity-Tracker/
├── contracts/
│   ├── retrospective-genius-simulator.clar
│   └── bear-market-cope-generator.clar
├── tests/
│   ├── retrospective-genius-simulator.test.ts
│   └── bear-market-cope-generator.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## Roadmap

- [ ] Add Web3 frontend interface
- [ ] Implement price oracle integration
- [ ] Add social features for community tracking
- [ ] Develop mobile application
- [ ] Integrate with major DeFi protocols
- [ ] Add advanced analytics dashboard

## License

MIT License - see LICENSE file for details

## Disclaimer

This project is for educational and entertainment purposes. It does not provide financial advice. Always do your own research (DYOR) before making investment decisions.

## Contact

- GitHub: [@bernardgabriel729-code](https://github.com/bernardgabriel729-code)
- Project Link: [https://github.com/bernardgabriel729-code/Crypto-FOMO-Intensity-Tracker](https://github.com/bernardgabriel729-code/Crypto-FOMO-Intensity-Tracker)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language documentation and community
- Open source contributors

---

Built with ❤️ on Stacks Blockchain
