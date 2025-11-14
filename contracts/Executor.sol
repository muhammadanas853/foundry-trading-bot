// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Executor - executes router calls and multicall, used by BotEngine
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract Executor is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    address public engine; // BotEngine sets this

    modifier onlyEngine() {
        require(msg.sender == engine, "Executor: only engine");
        _;
    }

    constructor(address _engine) {
        engine = _engine;
    }

    function setEngine(address _engine) external onlyOwner {
        engine = _engine;
    }

    /// @notice Called by BotEngine to execute the payload.
    /// Payload format for this simplified implementation:
    /// abi.encode(uint256 estimatedProfit, uint256 maxSlippageBps, uint256 maxGasWei, bytes[] calls)
    function runFromEngine(bytes calldata payload) external onlyEngine nonReentrant returns (uint256 profit) {
        // decode first three then calls
        (uint256 estimatedProfit, uint256 maxSlippageBps, uint256 maxGasWei, bytes[] memory calls) =
            abi.decode(payload, (uint256, uint256, uint256, bytes[]));
        // Execute calls sequentially - each element is a low-level call to a router or pair
        for (uint256 i = 0; i < calls.length; i++) {
            (address target, bytes memory data) = abi.decode(calls[i], (address, bytes));
            (bool ok, bytes memory ret) = target.call(data);
            require(ok, "Executor: call failed");
            // optional: parse ret for amounts etc
            delete ret;
        }
        // In a real system we'd compute actual profit by checking balances. For simplicity, return estimatedProfit
        return estimatedProfit;
    }

    // Helpers for approving tokens safely (not used in this minimal executor but handy)
    function safeApprove(IERC20 token, address spender, uint256 amount) external onlyOwner {
        token.safeApprove(spender, 0);
        token.safeApprove(spender, amount);
    }
}
