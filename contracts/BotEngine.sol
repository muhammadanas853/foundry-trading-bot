// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title BotEngine - central coordinator for on-chain strategies
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./Executor.sol";
import "./PriceAdapter.sol";
import "./RiskModule.sol";
import "./libraries/OrderMath.sol";

contract BotEngine is Ownable, ReentrancyGuard {
    Executor public executor;
    PriceAdapter public priceAdapter;
    RiskModule public riskModule;

    event StrategyExecuted(bytes32 indexed id, address indexed executorAddr, uint256 profit);
    event StrategyFailed(bytes32 indexed id, address indexed executorAddr, string reason);

    modifier onlyExecutor() {
        require(msg.sender == address(executor), "BotEngine: only executor");
        _;
    }

    constructor(address _executor, address _priceAdapter, address _riskModule) {
        executor = Executor(_executor);
        priceAdapter = PriceAdapter(_priceAdapter);
        riskModule = RiskModule(_riskModule);
    }

    function setExecutor(address _executor) external onlyOwner {
        executor = Executor(_executor);
    }

    function setPriceAdapter(address _adapter) external onlyOwner {
        priceAdapter = PriceAdapter(_adapter);
    }

    function setRiskModule(address _risk) external onlyOwner {
        riskModule = RiskModule(_risk);
    }

    /// @notice Execute a strategy via executor. Only callable by executor contract.
    /// @param id strategy id
    /// @param payload encoded instructions for executor.multicall (router calls etc)
    function executeStrategy(bytes32 id, bytes calldata payload) external nonReentrant onlyExecutor returns (uint256) {
        // Basic safety checks
        (uint256 estimatedProfit, uint256 maxSlippageBps, uint256 maxGasWei) =
            abi.decode(payload[:96], (uint256, uint256, uint256));
        // Use PriceAdapter to ensure price not stale (adapter may revert on stale)
        try priceAdapter.checkSafe() {
            // ok
        } catch Error(string memory reason) {
            emit StrategyFailed(id, msg.sender, reason);
            revert(reason);
        } catch {
            emit StrategyFailed(id, msg.sender, "price check failed");
            revert("price check failed");
        }

        // Ask risk module if this strategy is allowed
        require(riskModule.isAllowed(estimatedProfit, maxSlippageBps, maxGasWei), "BotEngine: risk refused");

        // Forward multicall to executor. Executor runs in its own context and is the one performing DEX calls.
        try executor.runFromEngine(payload) returns (uint256 profit) {
            emit StrategyExecuted(id, msg.sender, profit);
            return profit;
        } catch Error(string memory reason) {
            emit StrategyFailed(id, msg.sender, reason);
            revert(reason);
        } catch {
            emit StrategyFailed(id, msg.sender, "executor failed");
            revert("executor failed");
        }
    }

    // Allow owner to withdraw any ERC20 accidentally sent
    function rescueERC20(address token, address to) external onlyOwner {
        IERC20 t = IERC20(token);
        uint256 bal = t.balanceOf(address(this));
        require(bal > 0, "no balance");
        t.transfer(to, bal);
    }
}
