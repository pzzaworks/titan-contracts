// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/TitanToken.sol";
import "../src/TitanUSD.sol";
import "../src/Vault.sol";
import "../src/Earn.sol";
import "../src/Governor.sol";

/// @notice Vault and Earn owned by the timelocked Governor: admin changes need a proposal.
contract GovernedAdminTest is Test {
    TitanToken public token;
    TitanUSD public tusd;
    Vault public vault;
    Earn public earn;
    Governor public governor;

    address public deployer = makeAddr("deployer");
    address public voter = makeAddr("voter");

    uint256 public constant INITIAL_PRICE = 10000000; // $0.10
    uint256 public constant REWARD_RATE = 1e15;
    uint256 public constant TIMELOCK_DELAY = 1 days;

    function setUp() public {
        vm.startPrank(deployer);
        token = new TitanToken(deployer);
        tusd = new TitanUSD(deployer);
        vault = new Vault(address(token), address(tusd), INITIAL_PRICE, deployer);
        earn = new Earn(address(token), REWARD_RATE, deployer);
        governor = new Governor(address(token), 1_000_000e18, 1, 100, TIMELOCK_DELAY, 400);

        tusd.setMinter(address(vault), true);
        token.transfer(voter, 10_000_000e18);

        vault.transferOwnership(address(governor));
        tusd.transferOwnership(address(governor));
        earn.transferOwnership(address(governor));
        vm.stopPrank();

        vm.prank(voter);
        token.delegate(voter);
        vm.roll(block.number + 1);
    }

    function test_FormerOwnerCannotChangePrice() public {
        vm.prank(deployer);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, deployer));
        vault.setPrice(9000000);
    }

    function test_FormerOwnerCannotChangeRewardRate() public {
        vm.prank(deployer);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, deployer));
        earn.setRewardRate(0);
    }

    function test_FormerOwnerCannotAddMinter() public {
        vm.prank(deployer);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, deployer));
        tusd.setMinter(deployer, true);
    }

    function test_PriceChangesThroughProposal() public {
        uint256 id = _passProposal(address(vault), abi.encodeCall(Vault.setPrice, (12000000)));

        // Queued but still inside the timelock: nothing changes yet
        vm.expectRevert(Governor.TimelockNotPassed.selector);
        governor.execute(id);
        assertEq(vault.titanPrice(), INITIAL_PRICE);

        vm.warp(block.timestamp + TIMELOCK_DELAY);
        governor.execute(id);
        assertEq(vault.titanPrice(), 12000000);
    }

    function test_RewardRateChangesThroughProposal() public {
        uint256 id = _passProposal(address(earn), abi.encodeCall(Earn.setRewardRate, (2e15)));
        vm.warp(block.timestamp + TIMELOCK_DELAY);
        governor.execute(id);
        assertEq(earn.rewardRate(), 2e15);
    }

    function test_ProposalCannotBypassPriceBound() public {
        // Even a passed proposal cannot move the price more than the per-update bound
        uint256 id = _passProposal(address(vault), abi.encodeCall(Vault.setPrice, (1)));
        vm.warp(block.timestamp + TIMELOCK_DELAY);
        vm.expectRevert();
        governor.execute(id);
        assertEq(vault.titanPrice(), INITIAL_PRICE);
    }

    function _passProposal(address target, bytes memory data) internal returns (uint256 id) {
        address[] memory targets = new address[](1);
        targets[0] = target;
        uint256[] memory values = new uint256[](1);
        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = data;

        uint256 start = vm.getBlockNumber();
        vm.prank(voter);
        id = governor.propose(targets, values, calldatas, "Admin change");
        vm.roll(start + 2);
        vm.prank(voter);
        governor.castVote(id, 1);
        vm.roll(start + 103);
        governor.queue(id);
    }
}
