// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PriceAdapter - Chainlink + Uniswap reserve fallback
import "@openzeppelin/contracts/access/Ownable.sol";

interface AggregatorV3Interface {
    function latestRoundData()
        external
        view
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound);
}

interface IUniswapV2Pair {
    function getReserves() external view returns (uint112 r0, uint112 r1, uint32 ts);
    function token0() external view returns (address);
    function token1() external view returns (address);
}

contract PriceAdapter is Ownable {
    // Optional Chainlink feed (may be zero)
    AggregatorV3Interface public feed;
    uint256 public maxStaleness = 300; // seconds

    constructor(address _feed) {
        feed = AggregatorV3Interface(_feed);
    }

    function setFeed(address _feed) external onlyOwner {
        feed = AggregatorV3Interface(_feed);
    }

    function setMaxStaleness(uint256 s) external onlyOwner {
        maxStaleness = s;
    }

    /// @notice checkSafe will revert if price is stale or invalid
    function checkSafe() external view {
        if (address(feed) == address(0)) return;
        (, int256 answer,, uint256 updatedAt,) = feed.latestRoundData();
        require(answer > 0, "PriceAdapter: invalid price");
        require(block.timestamp - updatedAt <= maxStaleness, "PriceAdapter: stale price");
    }

    /// @notice Fallback reserve-based price — returns token1 per token0 with 18 decimals
    function pairPrice(address pair) external view returns (uint256 price, uint256 ts) {
        IUniswapV2Pair p = IUniswapV2Pair(pair);
        (uint112 r0, uint112 r1, uint32 timestamp) = p.getReserves();
        require(r0 > 0 && r1 > 0, "PriceAdapter: empty reserves");
        // price = (r1 * 1e18) / r0
        price = (uint256(r1) * 1e18) / uint256(r0);
        ts = timestamp;
    }
}
