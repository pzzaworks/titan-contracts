// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title TransferToGovernance
 * @notice Hands the already deployed Sepolia Earn, Vault and TitanUSD to the timelocked Governor,
 *         so the reward rate, the TITAN price and tUSD minters change only through a proposal.
 * @dev Run with the current owner's key. Ownership can only come back through governance.
 */
contract TransferToGovernance is Script {
    address public constant GOVERNOR = 0x79C8d515eC3Ffc85232feFDb4bfDfeA18833cf64;
    address public constant EARN = 0xa489c27280cE7a4beB9ff8B7dC8639026D2637F4;
    address public constant VAULT = 0x77c7AEa612CBF37c4fEDdc8f21B56A3F267e065b;
    address public constant TITAN_USD = 0xF0aa02Ee7cE6971082b72c6800069b72521A1F26;

    function run() external {
        uint256 pk = vm.envUint("PRIVATE_KEY");
        address sender = vm.addr(pk);

        if (GOVERNOR.code.length == 0) revert("Governor is not deployed on this chain");

        address[3] memory targets = [EARN, VAULT, TITAN_USD];

        vm.startBroadcast(pk);
        for (uint256 i = 0; i < targets.length; i++) {
            Ownable target = Ownable(targets[i]);
            address current = target.owner();
            if (current == GOVERNOR) {
                console.log("Already owned by Governor:", targets[i]);
                continue;
            }
            if (current != sender) revert("Sender is not the current owner");
            target.transferOwnership(GOVERNOR);
            console.log("Owner set to Governor:", targets[i]);
        }
        vm.stopBroadcast();
    }
}
