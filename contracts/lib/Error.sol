// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;
library Error {
    error InvalidSender(address sender);
    error InvalidReceiver(address receiver);
    error InsufficientBalance(address sender, uint256 balance, uint256 amount);
    error InsufficientAllowance(address spender, uint256 allowance, uint256 amount);
    error InvalidApprover(address owner);
    error InvalidSpender(address spender);
    error TotalSupplyMustBeGreaterThanZero();
    error InvalidAmount();
}

