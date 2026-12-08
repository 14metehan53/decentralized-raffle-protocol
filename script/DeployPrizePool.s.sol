// SPDX-License-Identifier: MIT
pragma solidity ^0.8.39;

import {Script} from "forge-std/Script.sol";
import {PrizePool} from "src/PrizePool.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {CreateSubscription} from "./Interactions.s.sol";

contract DeployPrizePool is Script {
    function run() public {}

    function deployPrizePool() public returns (PrizePool, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();

        if (config.subscriptionId == 0) {
            CreateSubscription createSubscription = new CreateSubscription();
            (config.subscriptionId, config.vrfCoordinator) = createSubscription
                .createSubscription(config.vrfCoordinator);
        }

        vm.startBroadcast();
        PrizePool prizePool = new PrizePool(
            config.entranceFee,
            config.interval,
            config.vrfCoordinator,
            config.gasLane,
            config.subscriptionId,
            config.callbackGasLimit
        );
        vm.stopBroadcast();

        return (prizePool, helperConfig);
    }
}
