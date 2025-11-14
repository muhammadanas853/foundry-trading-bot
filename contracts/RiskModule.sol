// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title RiskModule - small onchain risk checks
import "@openzeppelin/contracts/access/Ownable.sol";

contract RiskModule is Ownable {
    uint256 public minProfitWei = 1 wei;
    uint256 public maxSlippageBps = 200; // 2%
    uint256 public maxGasWei = 1 ether;

    event ConfigUpdated(uint256 minProfitWei, uint256 maxSlippageBps, uint256 maxGasWei);

    function setConfig(uint256 _minProfitWei, uint256 _maxSlippageBps, uint256 _maxGasWei) external onlyOwner {
        minProfitWei = _minProfitWei;
        maxSlippageBps = _maxSlippageBps;
        maxGasWei = _maxGasWei;
        emit ConfigUpdated(minProfitWei, maxSlippageBps, maxGasWei);
    }

    /// @notice Called by BotEngine to check if a strategy is allowed
    function isAllowed(uint256 estimatedProfitWei, uint256 slippageBps, uint256 gasWei) external view returns (bool) {
        if (estimatedProfitWei < minProfitWei) return false;
        if (slippageBps > maxSlippageBps) return false;
        if (gasWei > maxGasWei) return false;
        return true;
    }
}
