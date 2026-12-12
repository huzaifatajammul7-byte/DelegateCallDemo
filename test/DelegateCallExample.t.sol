// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console2} from "forge-std/Test.sol";
import {DelegateCallExample} from "../src/DelegateCallExample.sol";
import {DelegateCallLogic} from "../src/DelegateCallLogic.sol";

contract DelegateCallExampleTest is Test {
    DelegateCallExample public caller;
    DelegateCallLogic public logic;

    address public owner = address(this);
    address public alice = makeAddr("alice");

    event ValueSet(address indexed updater, uint256 newValue, address contextThis);
    event DelegateCallSucceeded(address indexed target, bytes data, bytes returnData);
    event DelegateCallFailed(address indexed target, bytes data, bytes returnData);

    function setUp() public {
        logic = new DelegateCallLogic();
        caller = new DelegateCallExample(address(logic));
        vm.deal(address(caller), 5 ether);
    }

    // ============ Deployment ============

    function test_Deployment() public view {
        assertEq(caller.implementation(), address(logic));
        assertEq(caller.owner(), owner);
        assertEq(caller.value(), 0);
        assertEq(caller.counter(), 0);
        // Logic contract's own storage should still be zero
        assertEq(logic.value(), 0);
        assertEq(logic.counter(), 0);
    }

    // ============ Successful delegatecall modifies CALLER storage ============

    function test_SetValue_ModifiesCallerStorage() public {
        caller.setValue(42);

        // Caller storage updated
        assertEq(caller.value(), 42);
        assertEq(caller.lastUpdater(), owner);

        // Logic contract storage UNCHANGED
        assertEq(logic.value(), 0);
        assertEq(logic.lastUpdater(), address(0));
    }

    function test_Increment_ModifiesCallerStorage() public {
        caller.increment();
        caller.increment();
        caller.increment();

        assertEq(caller.counter(), 3);
        assertEq(logic.counter(), 0); // logic untouched
    }

    function test_SetMessage() public {
        caller.setMessage("hello delegatecall");
        assertEq(caller.message(), "hello delegatecall");
        assertEq(logic.message(), ""); // logic untouched
    }

    // ============ Context: address(this), msg.sender, balance ============

    function test_ContextIsCaller() public {
        (address contextThis, address contextSender, uint256 contextBalance) =
            caller.getContextViaDelegate();

        // address(this) inside logic code == caller contract
        assertEq(contextThis, address(caller));
        // msg.sender is still the original external caller (this test contract)
        assertEq(contextSender, owner);
        // balance is the caller's balance
        assertEq(contextBalance, 5 ether);
    }

    // ============ Return data ============

    function test_ReturnData_GetValue() public {
        caller.setValue(99);

        bytes memory data = abi.encodeWithSignature("getValue()");
        (bool success, bytes memory returnData) = caller.execute(data);
        assertTrue(success);

        uint256 decoded = abi.decode(returnData, (uint256));
        assertEq(decoded, 99);
    }

    // ============ Failed delegatecall ============

    function test_TryAlwaysRevert() public {
        (bool success, bytes memory returnData) = caller.tryAlwaysRevert();
        assertFalse(success);
        assertTrue(returnData.length > 0);
    }

    function test_ExecuteAlwaysRevertPropagates() public {
        bytes memory data = abi.encodeWithSignature("alwaysRevert()");
        vm.expectRevert();
        caller.execute(data);
    }

    // ============ Access control ============

    function test_RevertWhen_NonOwnerSetValue() public {
        vm.prank(alice);
        vm.expectRevert(DelegateCallExample.DelegateCall__NotOwner.selector);
        caller.setValue(1);
    }

    function test_RevertWhen_NonOwnerExecute() public {
        vm.prank(alice);
        vm.expectRevert(DelegateCallExample.DelegateCall__NotOwner.selector);
        caller.execute(abi.encodeWithSignature("setValue(uint256)", 1));
    }

    function test_SetImplementation() public {
        DelegateCallLogic newLogic = new DelegateCallLogic();
        caller.setImplementation(address(newLogic));
        assertEq(caller.implementation(), address(newLogic));

        // Still works with new implementation
        caller.setValue(7);
        assertEq(caller.value(), 7);
    }

    function test_RevertWhen_NonOwnerSetImplementation() public {
        vm.prank(alice);
        vm.expectRevert(DelegateCallExample.DelegateCall__NotOwner.selector);
        caller.setImplementation(alice);
    }

    // ============ Storage isolation proof ============

    function test_LogicStorageStaysZeroAfterManyOps() public {
        caller.setValue(100);
        caller.increment();
        caller.increment();
        caller.setMessage("test");

        // All zeros on the logic contract itself
        assertEq(logic.value(), 0);
        assertEq(logic.counter(), 0);
        assertEq(logic.lastUpdater(), address(0));
        assertEq(bytes(logic.message()).length, 0);

        // Caller has the real data
        assertEq(caller.value(), 100);
        assertEq(caller.counter(), 2);
        assertEq(caller.message(), "test");
    }

    // ============ Fuzz ============

    function testFuzz_SetValue(uint256 v) public {
        caller.setValue(v);
        assertEq(caller.value(), v);
        assertEq(logic.value(), 0);
    }

    function testFuzz_Increment(uint8 times) public {
        times = uint8(bound(times, 1, 50));
        for (uint256 i = 0; i < times; i++) {
            caller.increment();
        }
        assertEq(caller.counter(), times);
        assertEq(logic.counter(), 0);
    }

    // ============ Direct call vs delegatecall contrast ============

    function test_DirectCallOnLogic_UsesLogicStorage() public {
        // Calling logic DIRECTLY (normal call) writes to logic's own storage
        logic.setValue(55);
        assertEq(logic.value(), 55);
        assertEq(caller.value(), 0); // caller unaffected
    }
}
