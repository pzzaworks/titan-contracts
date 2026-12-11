<p align="center">
  <img src="https://raw.githubusercontent.com/pzzaworks/titan-app/main/public/titan-logo.svg" alt="Titan DeFi" width="80" />
</p>

<h1 align="center">Titan DeFi</h1>

<p align="center">
  Smart contracts for the Titan DeFi protocol with Uniswap V4 integration.
</p>

<p align="center">
  <strong>Sepolia testnet demo, contracts unaudited.</strong>
</p>

<p align="center">
  <a href="https://titandefi.org"><img src="https://img.shields.io/badge/app-titandefi.org-243025" alt="Live App" /></a>
  <a href="https://book.getfoundry.sh/"><img src="https://img.shields.io/badge/Foundry-1C1C1C?logo=ethereum&logoColor=white" alt="Foundry" /></a>
  <a href="https://soliditylang.org/"><img src="https://img.shields.io/badge/Solidity-363636?logo=solidity&logoColor=white" alt="Solidity" /></a>
  <a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT" /></a>
</p>

## Contracts

- **TitanToken** - ERC-20 token with 100M supply
- **Earn** - Deposit ETH, earn TITAN rewards
- **StakedTitan** - Stake TITAN, receive sTITAN with ERC20Votes
- **Vault** - Overcollateralized lending (deposit TITAN, borrow tUSD)
- **TitanUSD** - Stablecoin minted against TITAN collateral
- **Governor** - On-chain governance with sTITAN voting power
- **Faucet** - Testnet token distribution
- **SwapRouter** - Uniswap V4 swap integration
- **LiquidityRouter** - Uniswap V4 liquidity management

### Admin controls

The deploy scripts hand Earn, Vault and TitanUSD to the timelocked Governor, so the reward rate, the TITAN price and tUSD minters change only through a passed proposal. The Vault price is a testnet stand-in for an oracle, and one update can move it to between 50% and 200% of the current price. For the contracts already on Sepolia, `script/TransferToGovernance.s.sol` does the handover; the deployed Vault predates the price bound, which applies from the next Vault deployment.

## Requirements

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Solidity 0.8.24+

## Installation

```bash
git clone https://github.com/pzzaworks/titan-contracts.git
cd titan-contracts
forge install
```

## Build

```bash
forge build
```

## Test

```bash
forge test
forge test -vvv          # Verbose
forge test --gas-report  # Gas reporting
forge coverage           # Coverage
```

## Deployment

Create `.env` file:

```env
PRIVATE_KEY=your_private_key
RPC_URL=https://ethereum-sepolia-rpc.publicnode.com
```

Deploy:

```bash
source .env
forge script script/SetupAll.s.sol --rpc-url $RPC_URL --broadcast
```

## Network

Contracts are deployed on **Ethereum Sepolia** testnet.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contact

Project Link: [https://github.com/pzzaworks/titan-contracts](https://github.com/pzzaworks/titan-contracts)
