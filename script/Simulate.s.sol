// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../contracts/BotEngine.sol";

/*
  This script demonstrates invoking the engine with a fake payload (local).
  Usage:
  forge script script/Simulate.s.sol --rpc-url $FORK_URL --private-key $DEPLOYER_PRIVATE_KEY --broadcast
*/
contract Simulate is Script {
    function run() external {
        vm.startBroadcast();

        // Set address of deployed engine in env or replace directly
        address engineAddr = vm.envAddress("ENGINE_ADDR");
        require(engineAddr != address(0), "ENGINE_ADDR not set");
        BotEngine engine = BotEngine(engineAddr);

        // Build a dummy payload: (estimatedProfit, slippageBps, gasWei, bytes[] calls)
        uint256 estimatedProfit = 1 ether;
        uint256 slippageBps = 50;
        uint256 gasWei = 1e15;

        // Correctly declare an empty calls array for demo — replace with actual encoded calls for real use
        bytes[] memory calls = new bytes[](0);

        bytes memory payload = abi.encode(estimatedProfit, slippageBps, gasWei, calls);

        // NOTE: In real flow, the Executor contract must be the caller of engine.executeStrategy.
        // This script only builds the payload and does not call engine.executeStrategy itself.
        vm.stopBroadcast();
    }
}