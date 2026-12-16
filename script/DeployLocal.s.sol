// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title DeployLocal
 * @notice Deploys the full Titan stack to a local Anvil fork of Ethereum Sepolia (`make fork`)
 * @dev Runs the SetupAll flow, then deploys TitanUSD and the Vault against the new TITAN token
 *      with the same governance handover as DeployVault. The forked Uniswap V4 contracts on
 *      Sepolia are used as they are. Broadcasts from Anvil's first prefunded dev account, so no
 *      real key is needed, and refuses to run on any chain other than the local fork.
 */

import {console} from "forge-std/console.sol";
import {SetupAll} from "./SetupAll.s.sol";
import {TitanUSD} from "../src/TitanUSD.sol";
import {Vault} from "../src/Vault.sol";

contract DeployLocal is SetupAll {
    // Chain ID that `make fork` gives the Anvil fork, distinct from Sepolia (11155111)
    uint256 public constant LOCAL_CHAIN_ID = 31337;

    // Anvil's default mnemonic: its accounts are public dev accounts prefunded on every Anvil node
    string public constant ANVIL_MNEMONIC = "test test test test test test test test test test test junk";

    // Initial TITAN price for the Vault: $0.10 with 8 decimals, as in DeployVault
    uint256 public constant INITIAL_TITAN_PRICE = 10000000;

    TitanUSD public titanUsd;
    Vault public vault;

    function run() external override {
        require(block.chainid == LOCAL_CHAIN_ID, "DeployLocal: start the local fork with make fork");

        uint256 deployerPrivateKey = vm.deriveKey(ANVIL_MNEMONIC, 0);

        _setup(deployerPrivateKey);
        _deployVault(deployerPrivateKey);
    }

    function _deployVault(uint256 deployerPrivateKey) internal {
        address deployer = vm.addr(deployerPrivateKey);

        console.log("\n--- Deploying Vault System ---");

        vm.startBroadcast(deployerPrivateKey);

        titanUsd = new TitanUSD(deployer);
        vault = new Vault(address(titanToken), address(titanUsd), INITIAL_TITAN_PRICE, deployer);
        titanUsd.setMinter(address(vault), true);

        // Same handover as DeployVault: price updates and tUSD minter changes need a proposal
        vault.transferOwnership(address(governor));
        titanUsd.transferOwnership(address(governor));

        vm.stopBroadcast();

        vm.writeJson(vm.toString(address(titanUsd)), DEPLOYMENT_FILE, ".contracts.titanUsd");
        vm.writeJson(vm.toString(address(vault)), DEPLOYMENT_FILE, ".contracts.vault");

        console.log("TitanUSD:", address(titanUsd));
        console.log("Vault:   ", address(vault));
        console.log("Vault and tUSD owner: Governor", address(governor));
        console.log("Added titanUsd and vault to", DEPLOYMENT_FILE);
    }
}
