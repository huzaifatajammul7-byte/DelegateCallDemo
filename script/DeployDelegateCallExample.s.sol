// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {DelegateCallLogic} from "../src/DelegateCallLogic.sol";
import {DelegateCallExample} from "../src/DelegateCallExample.sol";

/**
 * Anvil:
 *   export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
 *   forge script script/DeployDelegateCallExample.s.sol:DeployDelegateCallExample \
 *     --rpc-url http://127.0.0.1:8545 --broadcast
 *
 * Sepolia:
 *   source .env
 *   forge script script/DeployDelegateCallExample.s.sol:DeployDelegateCallExample \
 *     --rpc-url $SEPOLIA_RPC_URL --broadcast --verify
 */
contract DeployDelegateCallExample is Script {
    function setUp() public {}

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        DelegateCallLogic logic = new DelegateCallLogic();
        DelegateCallExample caller = new DelegateCallExample(address(logic));

        console2.log("DelegateCallLogic  deployed at:", address(logic));
        console2.log("DelegateCallExample deployed at:", address(caller));
        console2.log("Implementation set to:", caller.implementation());
        console2.log("Owner:", caller.owner());

        vm.stopBroadcast();
    }
}
