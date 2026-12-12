// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title DelegateCallLogic
 * @notice Implementation / logic contract whose CODE is executed via delegatecall.
 *
 * IMPORTANT STORAGE LAYOUT
 * ------------------------
 * When Contract A does `delegatecall` into this contract, the CODE of this
 * contract runs, but it reads/writes the STORAGE of Contract A.
 *
 * Therefore the storage variables declared here must occupy the SAME slots
 * as the corresponding variables in the caller (DelegateCallExample).
 *
 * Layout used (must match DelegateCallExample):
 *   slot 0: address implementation   (only on caller – we reserve it)
 *   slot 1: address owner            (only on caller – we reserve it)
 *   slot 2: uint256 value
 *   slot 3: address lastUpdater
 *   slot 4: uint256 counter
 *   slot 5: string  message
 *
 * We declare dummy/reserved slots 0 and 1 so that `value` lands on slot 2.
 */
contract DelegateCallLogic {
    // ---- Reserved to match caller layout (slots 0 and 1) ----
    // These exist only so the real variables below align with the caller.
    // When this contract is used via delegatecall they are NEVER read/written
    // as "this contract's" storage – they touch the caller's slots.
    address private _reservedImplementation; // slot 0
    address private _reservedOwner;          // slot 1

    // ---- Real logic state (slots 2+) – written into the CALLER's storage ----
    uint256 public value;           // slot 2
    address public lastUpdater;     // slot 3
    uint256 public counter;         // slot 4
    string  public message;         // slot 5 (string is a bit more complex, but fine for demo)

    // ============ Events ============
    // Events are emitted from the caller's context (address(this) == caller).
    event ValueSet(address indexed updater, uint256 newValue, address contextThis);
    event CounterIncremented(address indexed updater, uint256 newCounter);
    event MessageSet(address indexed updater, string newMessage);
    event ContextInfo(address contextThis, address contextSender, uint256 contextBalance);

    // ============ Custom Errors ============
    error Logic__AlwaysReverts();

    // ============ Logic functions (run in caller's context via delegatecall) ============

    /**
     * @notice Sets `value` in the CALLER's storage.
     */
    function setValue(uint256 newValue) external {
        value = newValue;
        lastUpdater = msg.sender;
        emit ValueSet(msg.sender, newValue, address(this));
    }

    /**
     * @notice Increments counter in the CALLER's storage.
     */
    function increment() external {
        unchecked {
            counter += 1;
        }
        lastUpdater = msg.sender;
        emit CounterIncremented(msg.sender, counter);
    }

    /**
     * @notice Sets a message string in the CALLER's storage.
     */
    function setMessage(string calldata newMessage) external {
        message = newMessage;
        lastUpdater = msg.sender;
        emit MessageSet(msg.sender, newMessage);
    }

    /**
     * @notice Returns context info to prove delegatecall semantics:
     *         - address(this)  == caller contract
     *         - msg.sender     == original external caller
     *         - balance        == caller's balance
     */
    function getContext() external view returns (address, address, uint256) {
        return (address(this), msg.sender, address(this).balance);
    }

    /**
     * @notice Emits context info as an event (useful in tests / traces).
     */
    function emitContext() external {
        emit ContextInfo(address(this), msg.sender, address(this).balance);
    }

    /**
     * @notice Always reverts – used to test failed delegatecall handling.
     */
    function alwaysRevert() external pure {
        revert Logic__AlwaysReverts();
    }

    /**
     * @notice Returns the current value (from caller's storage when via delegatecall).
     */
    function getValue() external view returns (uint256) {
        return value;
    }
}
