// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "../src/LiquidityRouter.sol";
import "../src/interfaces/IPoolManager.sol";
import "../src/interfaces/IStateView.sol";

contract FundsTestToken is ERC20 {
    constructor(string memory name) ERC20(name, name) {
        _mint(msg.sender, 1_000_000 ether);
    }
}

/// @dev Plays the v4 PoolManager: returns a scripted caller delta and records each position salt.
contract FundsMockPoolManager is IPoolManager {
    LiquidityRouter public router;
    int256 public nextCallerDelta;
    bytes32[] public salts;

    function setRouter(LiquidityRouter router_) external {
        router = router_;
    }

    function setCallerDelta(int128 delta0, int128 delta1) external {
        nextCallerDelta = (int256(delta0) << 128) | int256(uint256(uint128(delta1)));
    }

    function saltCount() external view returns (uint256) {
        return salts.length;
    }

    function unlock(bytes calldata data) external override returns (bytes memory) {
        return router.unlockCallback(data);
    }

    function modifyLiquidity(PoolKey memory, ModifyLiquidityParams memory params, bytes calldata)
        external
        override
        returns (int256, int256)
    {
        salts.push(params.salt);
        return (nextCallerDelta, 0);
    }

    function settle() external payable override returns (uint256) {
        return msg.value;
    }

    function take(address currency, address to, uint256 amount) external override {
        if (currency == address(0)) {
            payable(to).transfer(amount);
        } else {
            IERC20(currency).transfer(to, amount);
        }
    }

    function sync(address) external pure override {}

    function initialize(PoolKey memory, uint160) external pure override returns (int24) {
        return 0;
    }

    function swap(PoolKey calldata, SwapParams calldata, bytes calldata) external pure override returns (int256) {
        revert("not used");
    }

    receive() external payable {}
}

contract FundsMockStateView is IStateView {
    function getSlot0(bytes32) external pure override returns (uint160, int24, uint24, uint24) {
        return (79228162514264337593543950336, 0, 0, 3000); // price 1.0
    }

    function getLiquidity(bytes32) external pure override returns (uint128) {
        return 0;
    }
}

/// @notice Who pays, who gets refunded, and whose position a call touches.
contract LiquidityRouterFundsTest is Test {
    LiquidityRouter internal router;
    FundsMockPoolManager internal pool;
    FundsTestToken internal tokenA;
    FundsTestToken internal tokenB;

    address internal payer = makeAddr("payer");
    address internal other = makeAddr("other");

    function setUp() public {
        pool = new FundsMockPoolManager();
        router = new LiquidityRouter(address(pool), address(new FundsMockStateView()), address(this));
        pool.setRouter(router);

        tokenA = new FundsTestToken("A");
        tokenB = new FundsTestToken("B");
        if (address(tokenA) > address(tokenB)) (tokenA, tokenB) = (tokenB, tokenA);

        for (uint256 i = 0; i < 2; i++) {
            address user = i == 0 ? payer : other;
            tokenA.transfer(user, 1_000 ether);
            tokenB.transfer(user, 1_000 ether);
            vm.startPrank(user);
            tokenA.approve(address(router), type(uint256).max);
            tokenB.approve(address(router), type(uint256).max);
            vm.stopPrank();
            vm.deal(user, 100 ether);
        }
    }

    function _params(address token0, address token1, uint256 amount0, uint256 amount1, address recipient)
        internal
        pure
        returns (LiquidityRouter.AddLiquidityParams memory)
    {
        return LiquidityRouter.AddLiquidityParams({
            token0: token0,
            token1: token1,
            fee: 3000,
            tickSpacing: 60,
            tickLower: -600,
            tickUpper: 600,
            amount0Desired: amount0,
            amount1Desired: amount1,
            amount0Min: 0,
            amount1Min: 0,
            recipient: recipient
        });
    }

    // ============ Native value ============

    function test_NativeAdd_RequiresExactValue() public {
        vm.prank(payer);
        vm.expectRevert(abi.encodeWithSelector(LiquidityRouter.InvalidNativeValue.selector, 10 ether, 1 ether));
        router.addLiquidity{value: 1 ether}(_params(address(0), address(tokenB), 10 ether, 10 ether, payer));
    }

    function test_NativeAdd_CannotSpendEthLeftInRouter() public {
        vm.deal(address(router), 50 ether);
        pool.setCallerDelta(-10 ether, -10 ether);
        vm.prank(other);
        vm.expectRevert(abi.encodeWithSelector(LiquidityRouter.InvalidNativeValue.selector, 10 ether, 0));
        router.addLiquidity(_params(address(0), address(tokenB), 10 ether, 10 ether, other));
        assertEq(address(router).balance, 50 ether);
    }

    function test_ERC20Add_RejectsAttachedValue() public {
        vm.prank(payer);
        vm.expectRevert(abi.encodeWithSelector(LiquidityRouter.InvalidNativeValue.selector, 0, 1 ether));
        router.addLiquidity{value: 1 ether}(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, payer));
    }

    // ============ Refunds ============

    function test_Add_RefundsUnusedTokensToThePayer() public {
        pool.setCallerDelta(-6 ether, -10 ether);
        uint256 payerA = tokenA.balanceOf(payer);
        uint256 otherA = tokenA.balanceOf(other);

        vm.prank(payer);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, other));

        assertEq(tokenA.balanceOf(payer), payerA - 6 ether, "payer gets the unused 4 back");
        assertEq(tokenA.balanceOf(other), otherA, "recipient is not paid with the payer's excess");
        assertEq(tokenA.balanceOf(address(router)), 0);
        assertEq(tokenB.balanceOf(address(router)), 0);
    }

    function test_NativeAdd_RefundsUnusedEth() public {
        pool.setCallerDelta(-3 ether, -10 ether);
        uint256 before = payer.balance;

        vm.prank(payer);
        router.addLiquidity{value: 10 ether}(_params(address(0), address(tokenB), 10 ether, 10 ether, payer));

        assertEq(payer.balance, before - 3 ether);
        assertEq(address(router).balance, 0);
    }

    function test_Add_RevertsWhenThePoolAsksForMoreThanWasSent() public {
        // Funds already in the router (another user's) must never cover the difference.
        tokenA.transfer(address(router), 100 ether);
        pool.setCallerDelta(-11 ether, -10 ether);
        vm.prank(payer);
        vm.expectRevert(LiquidityRouter.InvalidAmounts.selector);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, payer));
    }

    // ============ Per-owner positions ============

    function test_EachOwnerGetsItsOwnV4Position() public {
        pool.setCallerDelta(-10 ether, -10 ether);
        vm.prank(payer);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, payer));
        vm.prank(other);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, other));

        assertEq(pool.salts(0), bytes32(uint256(uint160(payer))));
        assertEq(pool.salts(1), bytes32(uint256(uint160(other))));
    }

    function test_CollectFees_TouchesOnlyTheCallersPosition() public {
        pool.setCallerDelta(-10 ether, -10 ether);
        vm.prank(payer);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, payer));
        vm.prank(other);
        router.addLiquidity(_params(address(tokenA), address(tokenB), 10 ether, 10 ether, other));

        pool.setCallerDelta(0, 0);
        vm.prank(other);
        router.collectFees(
            LiquidityRouter.CollectFeesParams({
                token0: address(tokenA),
                token1: address(tokenB),
                fee: 3000,
                tickSpacing: 60,
                tickLower: -600,
                tickUpper: 600,
                recipient: other
            })
        );

        assertEq(pool.salts(pool.saltCount() - 1), bytes32(uint256(uint160(other))));
    }
}
