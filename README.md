<p align="center">
  <img src="https://raw.githubusercontent.com/pzzaworks/titan-app/main/public/titan-logo.svg" alt="Titan DeFi" width="80" />
</p>

<h1 align="center">Titan DeFi Contracts</h1>

<p align="center">
  Solidity smart contracts for the Titan DeFi protocol: token, staking, liquid staking, CDP vault, governance, faucet and Uniswap V4 routers.
</p>

<p align="center">
  <strong>Sepolia testnet demo, contracts unaudited. Test tokens only, no real funds.</strong>
</p>

> [!WARNING]
> Titan now lives only at [titan.pzza.works](https://titan.pzza.works). The old domain, `titandefi.org`, is being retired and anyone can buy it once its registration runs out. Never connect a wallet there.

<p align="center">
  <a href="https://titan.pzza.works"><img src="https://img.shields.io/badge/app-titan.pzza.works-243025" alt="Live App" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/pzzaworks/titan-contracts" alt="License: MIT" /></a>
  <a href="https://github.com/pzzaworks/titan-contracts/discussions"><img src="https://img.shields.io/github/discussions/pzzaworks/titan-contracts" alt="GitHub Discussions" /></a>
  <a href="https://book.getfoundry.sh/"><img src="https://img.shields.io/badge/Foundry-1C1C1C?logo=ethereum&logoColor=white" alt="Foundry" /></a>
  <a href="https://soliditylang.org/"><img src="https://img.shields.io/badge/Solidity-363636?logo=solidity&logoColor=white" alt="Solidity" /></a>
</p>

## Overview

Titan DeFi is an experimental DeFi app on the Ethereum Sepolia testnet. This repository holds its smart contracts, built and tested with Foundry on top of OpenZeppelin Contracts. Swaps and liquidity go through Uniswap V4 pools on Sepolia; the other features are Titan's own contracts.

| Repository | Description |
| --- | --- |
| [titan-app](https://github.com/pzzaworks/titan-app) | Next.js web app, live at [titan.pzza.works](https://titan.pzza.works) |
| [titan-contracts](https://github.com/pzzaworks/titan-contracts) (this repo) | Solidity contracts (Foundry) |

## Contracts

| Contract | Description |
| --- | --- |
| [`TitanToken`](src/TitanToken.sol) | TITAN, an ERC-20 with ERC20Votes and ERC20Permit. 100M initial supply, 1B max supply, owner-only minting. |
| [`Earn`](src/Earn.sol) | Stake TITAN and earn TITAN rewards at a configurable rate, with no lockup period. |
| [`StakedTitan`](src/StakedTitan.sol) | sTITAN liquid staking token. Deposit TITAN to mint sTITAN at an exchange rate that grows with rewards; sTITAN carries governance voting power. |
| [`Vault`](src/Vault.sol) | Overcollateralized lending: deposit TITAN, borrow tUSD. 150% minimum collateral ratio, liquidation below 110% with a 10% liquidator bonus. |
| [`TitanUSD`](src/TitanUSD.sol) | tUSD stablecoin, minted and burned only by authorized minters (the Vault). |
| [`Governor`](src/Governor.sol) | On-chain governance with snapshot-based voting on sTITAN, proposal threshold, quorum and a timelock before execution. |
| [`Faucet`](src/Faucet.sol) | Testnet TITAN faucet with one claim per address per cooldown period (24 hours in the deploy script). |
| [`SwapRouter`](src/SwapRouter.sol) | Swap router for Uniswap V4 pools, using the PoolManager unlock callback. |
| [`LiquidityRouter`](src/LiquidityRouter.sol) | Uniswap V4 pool initialization, add and remove liquidity, and fee collection. |

Supporting interfaces and math libraries (TickMath, LiquidityAmounts, FullMath) are in [`src/interfaces`](src/interfaces) and [`src/libraries`](src/libraries).

### Admin controls

The deploy scripts hand Earn, Vault and TitanUSD to the timelocked Governor, so the reward rate, the TITAN price and tUSD minters change only through a passed proposal. The Vault price is a testnet stand-in for an oracle, and one update can move it to between 50% and 200% of the current price. For the contracts already on Sepolia, `script/TransferToGovernance.s.sol` does the handover; the deployed Vault predates the price bound, which applies from the next Vault deployment.

## Deployments

The contracts are deployed on **Ethereum Sepolia** (chain ID 11155111). These addresses are the ones referenced by the scripts in this repository:

| Contract | Address | Referenced in |
| --- | --- | --- |
| TitanToken | [`0xC673006330aF18FEaa6eb5c190a9Be74865b0F34`](https://sepolia.etherscan.io/address/0xC673006330aF18FEaa6eb5c190a9Be74865b0F34) | `script/DeployVault.s.sol` |
| Earn | [`0xa489c27280cE7a4beB9ff8B7dC8639026D2637F4`](https://sepolia.etherscan.io/address/0xa489c27280cE7a4beB9ff8B7dC8639026D2637F4) | `script/TransferToGovernance.s.sol` |
| Governor | [`0x79C8d515eC3Ffc85232feFDb4bfDfeA18833cf64`](https://sepolia.etherscan.io/address/0x79C8d515eC3Ffc85232feFDb4bfDfeA18833cf64) | `script/TransferToGovernance.s.sol` |
| Vault | [`0x77c7AEa612CBF37c4fEDdc8f21B56A3F267e065b`](https://sepolia.etherscan.io/address/0x77c7AEa612CBF37c4fEDdc8f21B56A3F267e065b) | `script/TransferToGovernance.s.sol` |
| TitanUSD | [`0xF0aa02Ee7cE6971082b72c6800069b72521A1F26`](https://sepolia.etherscan.io/address/0xF0aa02Ee7cE6971082b72c6800069b72521A1F26) | `script/TransferToGovernance.s.sol` |
| LiquidityRouter | [`0x92BCC26C5b6f3124ab034fDC7D19bB9895061725`](https://sepolia.etherscan.io/address/0x92BCC26C5b6f3124ab034fDC7D19bB9895061725) | `script/AddLiquiditySimple.s.sol` |

The full set used by the app, including StakedTitan, Faucet and SwapRouter, is in [titan-app `src/config/index.ts`](https://github.com/pzzaworks/titan-app/blob/main/src/config/index.ts).

## Requirements

- [Foundry](https://book.getfoundry.sh/getting-started/installation) (`forge`)
- Node.js and npm, only for the Solidity linter and formatter

The compiler is pinned to solc 0.8.28 with `via_ir` and the optimizer enabled in [`foundry.toml`](foundry.toml).

## Installation

```bash
git clone --recurse-submodules https://github.com/pzzaworks/titan-contracts.git
cd titan-contracts
npm install   # optional: solhint and prettier
```

Dependencies are git submodules in `lib/`, pinned in [`.gitmodules`](.gitmodules) and [`foundry.lock`](foundry.lock): forge-std v1.15.0 and OpenZeppelin Contracts v5.6.1. If you cloned without `--recurse-submodules`, run `forge install` (or `git submodule update --init --recursive`) to fetch them.

## Build and test

```bash
forge build
forge test
forge test -vvv          # verbose traces
forge test --gas-report  # gas report
forge coverage           # coverage
```

The tests in [`test/`](test) cover TitanToken, Earn, StakedTitan, Vault, Governor, Faucet and SwapRouter, plus LiquidityRouter fund handling and the governance handover of admin roles (`GovernedAdmin.t.sol`).

### Lint and format

```bash
npm run lint       # solhint on src/
npm run lint:fix   # solhint with --fix
npm run format     # prettier for src/, test/ and script/
```

## Deployment

Copy the example environment file and fill in your values. Never commit `.env`.

```bash
cp .env.example .env
```

| Variable | Used by |
| --- | --- |
| `SEPOLIA_RPC_URL` | RPC endpoint passed to `forge script` |
| `PRIVATE_KEY` | Deployer key, read by every script |
| `GOVERNOR_ADDRESS` | `script/DeployVault.s.sol`: Governor that receives Vault and TitanUSD ownership |
| `SECOND_VOTER_PRIVATE_KEY` | Governance test scripts that vote from a second wallet |
| `ETHERSCAN_API_KEY` | Contract verification |

[`foundry.toml`](foundry.toml) maps `SEPOLIA_RPC_URL` and `ETHERSCAN_API_KEY` to a `sepolia` alias, so `--rpc-url sepolia` and `--verify` work once `.env` is loaded.

Deploy the core protocol to Sepolia:

```bash
source .env
forge script script/SetupAll.s.sol --rpc-url $SEPOLIA_RPC_URL --broadcast
```

`SetupAll` deploys TitanToken, Earn, StakedTitan, Governor, Faucet, SwapRouter and LiquidityRouter, funds the Faucet and Earn, initializes the TITAN/WETH Uniswap V4 pool, wraps 0.5 ETH to WETH and sets the approvals for adding liquidity, hands Earn to the Governor and writes the addresses to `deployments-dev.json` (gitignored). The deployer needs Sepolia ETH for gas plus the 0.5 ETH that gets wrapped.

Then deploy the lending system, which hands Vault and TitanUSD to the Governor:

```bash
GOVERNOR_ADDRESS=0x... forge script script/DeployVault.s.sol --rpc-url $SEPOLIA_RPC_URL --broadcast
```

### Local Sepolia fork

To try a full deployment without spending Sepolia ETH, run it against a local Anvil fork of Ethereum Sepolia. The [`Makefile`](Makefile) reads `SEPOLIA_RPC_URL` from `.env`:

```bash
make fork           # Anvil fork of Sepolia on 127.0.0.1:8645, chain ID 31337
make deploy-local   # in a second terminal
```

`make deploy-local` runs [`script/DeployLocal.s.sol`](script/DeployLocal.s.sol): the `SetupAll` flow plus TitanUSD and the Vault against the new TITAN token, with the same Governor handover as `DeployVault`. It broadcasts from Anvil's first prefunded dev account, so no real key is needed, refuses to run on any chain other than the local fork, and writes every address, including `titanUsd` and `vault`, to `deployments-dev.json`. The fork uses its own port so it does not collide with other nodes on the default 8545. `make help` lists the other targets (`build`, `test`, `clean`, `install`).

`script/` also contains maintenance scripts for the live Sepolia deployment (pool liquidity, governance proposals and votes, reward rates). Read a script before running it; several of them use hardcoded Sepolia addresses.

## Community

- Questions and ideas: [GitHub Discussions](https://github.com/pzzaworks/titan-contracts/discussions)
- Bugs and feature requests: [GitHub Issues](https://github.com/pzzaworks/titan-contracts/issues)

## Contributing

Contributions are welcome. For larger changes, open an issue or a discussion first. Before opening a pull request, run `forge build`, `forge test` and `npm run lint`, and add tests for new behavior. Frontend changes belong in [titan-app](https://github.com/pzzaworks/titan-app).

## Security

These contracts have not been audited and are deployed on a testnet only. Do not use them with real funds. Please do not report security issues in public issues or discussions. Report them privately through [GitHub private vulnerability reporting](https://github.com/pzzaworks/titan-contracts/security/advisories/new) instead.

## License

Released under the [MIT License](LICENSE).
