// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/// @title OrderMath - tiny math helpers
library OrderMath {
    /// @notice Apply slippage in BPS (basis points)
    function applySlippage(uint256 amount, uint256 bps) internal pure returns (uint256) {
        require(bps <= 10000, "OrderMath: invalid bps");
        return (amount * (10000 - bps)) / 10000;
    }

    /// @notice Returns if profit after fees > 0
    function profitable(uint256 gross, uint256 fees) internal pure returns (bool) {
        return gross > fees;
    }
}
