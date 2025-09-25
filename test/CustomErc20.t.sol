// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { Test } from "forge-std/Test.sol";
import { CustomERC20 } from "../contracts/CustomERC20.sol";
import { Error } from "../contracts/lib/Error.sol";
import { Event } from "../contracts/lib/Event.sol";


contract CustomERC20Test is Test {
    CustomERC20 erc20;

    address deployer = address(0x1);
    address account1 = address(0x2);
    address account2 = address(0x3);

    string tokenName = "SPARK";
    string tokenSymbol = "SPK";
    uint8 decimals = 18;

    function setUp() public {
        // Deploy a fresh ERC20 instance before every test.
        // Deployer gets 1000 * decimals (i.e. 1000 * 18 = 18000 tokens).
        erc20 = new CustomERC20(tokenName, tokenSymbol, decimals, deployer);
    }

    // ------------------------
    // Deployment
    // ------------------------

    /// Checks name, symbol, decimals, total supply, and deployer balance.
    function testDeployementSetup() public view {
        assertEq(erc20.name(), tokenName);
        assertEq(erc20.symbol(), tokenSymbol);
        assertEq(erc20.decimals(), decimals);
        assertEq(erc20.totalSupply(), 18000);
        assertEq(erc20.balanceOf(deployer), 18000);
    }

    // ------------------------
    // Mint
    // ------------------------

    /// with a custom InvalidReceiver error.
    function testMintShouldRevertIfAddressZero() public {
        uint256 amountToMint = 1000 ether;
        address addrZero = address(0x0);
        uint256 totalSupplyBeforeMint = erc20.totalSupply();

        vm.expectRevert(
            abi.encodeWithSelector(Error.InvalidReceiver.selector, addrZero)
        );
        erc20.testMint(addrZero, amountToMint);

        // Supply should remain unchanged
        assertEq(erc20.totalSupply(), totalSupplyBeforeMint);
    }

    /// @notice Minting with a zero amount should revert
    /// with the InvalidAmount custom error.
    function testMintShouldRevertIfAmountIsZero() public {
        vm.expectRevert(Error.InvalidAmount.selector);
        erc20.testMint(account1, 0);
    }

    /// both the recipient's balance and the total supply.
    function testMintShouldIncreaseSupplyAndBalance() public {
        uint256 amountToMint = 1 ether;
        uint256 totalSupplyBefore = erc20.totalSupply();
        uint256 balanceBefore = erc20.balanceOf(deployer);

        erc20.testMint(deployer, amountToMint);

        assertEq(erc20.totalSupply(), totalSupplyBefore + amountToMint);
        assertEq(erc20.balanceOf(deployer), balanceBefore + amountToMint);
    }

    // ------------------------
    // Transfer
    // ------------------------

    /// balances should update, and Transfer event should emit.
    function testTransferShouldWork() public {
        uint256 amount = 100;
        vm.prank(deployer);

        vm.expectEmit(true, true, false, true);
        emit Event.Transfer(deployer, account1, amount);

        erc20.transfer(account1, amount);

        assertEq(erc20.balanceOf(deployer), 18000 - amount);
        assertEq(erc20.balanceOf(account1), amount);
    }

    /// should revert with InsufficientBalance.
    function testTransferShouldRevertIfInsufficientBalance() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                Error.InsufficientBalance.selector,
                account1,
                0,
                100
            )
        );
        vm.prank(account1);
        erc20.transfer(account2, 100);
    }

    // ------------------------
    // Approve
    // ------------------------

    /// and emit an Approval event.
    function testApproveShouldSetAllowance() public {
        uint256 amount = 500;

        vm.prank(deployer);
        vm.expectEmit(true, true, false, true);
        emit Event.Approval(deployer, account1, amount);

        erc20.approve(account1, amount);

        assertEq(erc20.allowance(deployer, account1), amount);
    }

    /// with InvalidSpender custom error.
    function testApproveShouldRevertIfSpenderZero() public {
        vm.prank(deployer);
        vm.expectRevert(
            abi.encodeWithSelector(Error.InvalidSpender.selector, address(0))
        );
        erc20.approve(address(0), 100);
    }

    // ------------------------
    // Burn
    // ------------------------

    /// the target account's balance.
    function testBurnShouldDecreaseBalanceAndSupply() public {
        uint256 amount = 100;
        uint256 totalSupplyBefore = erc20.totalSupply();

        erc20.testBurn(deployer, amount);

        assertEq(erc20.totalSupply(), totalSupplyBefore - amount);
        assertEq(erc20.balanceOf(deployer), 18000 - amount);
    }

    /// with InsufficientBalance error.
    function testBurnShouldRevertIfInsufficientBalance() public {
        vm.expectRevert(
            abi.encodeWithSelector(
                Error.InsufficientBalance.selector,
                account1,
                0,
                10
            )
        );
        erc20.testBurn(account1, 10);
    }

    // ------------------------
    // Spend Allowance
    // ------------------------

    /// by the spent amount, but not below zero.
    function testSpendAllowanceShouldDecreaseAllowance() public {
        uint256 amount = 200;

        vm.prank(deployer);
        erc20.approve(account1, amount);

        assertEq(erc20.allowance(deployer, account1), amount);

        erc20.testSpendAllowance(deployer, account1, 100);

        assertEq(erc20.allowance(deployer, account1), amount - 100);
    }

    /// with InsufficientAllowance error.
    function testSpendAllowanceShouldRevertIfNotEnough() public {
        vm.prank(deployer);
        erc20.approve(account1, 50);

        vm.expectRevert(
            abi.encodeWithSelector(
                Error.InsufficientAllowance.selector,
                account1,
                50,
                100
            )
        );
        erc20.testSpendAllowance(deployer, account1, 100);
    }

    // ------------------------
    // TransferFrom (extra cases)
    // ------------------------

    /// with InsufficientAllowance error.
    function testTransferFromShouldRevertIfNoAllowance() public {
        uint256 amount = 10;

        // Mint some tokens to account1 first
        erc20.testMint(account1, amount);

        vm.prank(account2);
        vm.expectRevert(
            abi.encodeWithSelector(
                Error.InsufficientAllowance.selector,
                account2,
                0,
                amount
            )
        );
        erc20.transferFrom(account1, account2, amount);
    }

    /// has enough allowance, and should consume allowance fully.
    function testTransferFromShouldWorkWithAllowance() public {
        uint256 amount = 100;

        // Mint tokens to account1
        erc20.testMint(account1, amount);

        // Account1 approves account2 as spender
        vm.prank(account1);
        erc20.approve(account2, amount);

        // Account2 transfers tokens on behalf of account1
        vm.prank(account2);
        erc20.transferFrom(account1, account2, amount);

        assertEq(erc20.balanceOf(account1), 0);
        assertEq(erc20.balanceOf(account2), amount);
        assertEq(erc20.allowance(account1, account2), 0);
    }
}
