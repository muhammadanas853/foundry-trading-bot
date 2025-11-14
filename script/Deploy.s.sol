// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../contracts/Executor.sol";
import "../contracts/PriceAdapter.sol";
import "../contracts/RiskModule.sol";
import "../contracts/BotEngine.sol";

/*
  Usage:
  forge script script/Deploy.s.sol --broadcast --private-key $DEPLOYER_PRIVATE_KEY --rpc-url $FORK_URL
*/

contract DeployScript is Script {
    function run() external {
        vm.startBroadcast();
        // deploy minimal components. Replace feed address with real chainlink if needed.
        PriceAdapter pa = new PriceAdapter(address(0));
        RiskModule rm = new RiskModule();
        Executor ex = new Executor(address(0)); // set engine later
        BotEngine be = new BotEngine(address(ex), address(pa), address(rm));
        ex.setEngine(address(be));
        vm.stopBroadcast();
    }
}
