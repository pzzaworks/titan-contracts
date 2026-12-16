.PHONY: fork deploy-local test build clean install help

# Load SEPOLIA_RPC_URL and the other settings from .env when it exists
-include .env
export SEPOLIA_RPC_URL

# Local Anvil fork on its own port, so it never collides with another project's node
# on the default 8545. The chain ID differs from Sepolia (11155111) so local
# transactions can never be replayed there; DeployLocal checks it.
LOCAL_PORT := 8645
LOCAL_RPC_URL := http://127.0.0.1:$(LOCAL_PORT)
LOCAL_CHAIN_ID := 31337

# Default target
help:
	@echo "Titan Contracts - Available Commands:"
	@echo ""
	@echo "  make fork          - Start Anvil with an Ethereum Sepolia fork (needs SEPOLIA_RPC_URL)"
	@echo "  make deploy-local  - Deploy all contracts to the local fork"
	@echo "  make test          - Run all tests"
	@echo "  make build         - Build all contracts"
	@echo "  make clean         - Clean build artifacts"
	@echo "  make install       - Install dependencies"
	@echo ""

# Start Anvil with an Ethereum Sepolia fork. The URL is passed through the
# environment so a keyed RPC URL is not echoed to the terminal.
fork:
	@test -n "$$SEPOLIA_RPC_URL" || { echo "SEPOLIA_RPC_URL is not set; copy .env.example to .env"; exit 1; }
	@echo "Starting Anvil with an Ethereum Sepolia fork on port $(LOCAL_PORT), chain ID $(LOCAL_CHAIN_ID)..."
	anvil --fork-url "$$SEPOLIA_RPC_URL" --port $(LOCAL_PORT) --chain-id $(LOCAL_CHAIN_ID) --block-time 2

# Deploy all contracts to the local fork started by `make fork`
deploy-local:
	@echo "Deploying contracts to the local fork..."
	forge script script/DeployLocal.s.sol:DeployLocal --rpc-url $(LOCAL_RPC_URL) --broadcast -vvv

# Run tests
test:
	forge test -vvv

# Build contracts
build:
	forge build

# Clean build artifacts
clean:
	forge clean
	rm -rf cache out

# Install dependencies
install:
	forge install
	npm install
