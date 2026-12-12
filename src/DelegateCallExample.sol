// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title DelegateCallExample
 * @notice Educational contract demonstrating low-level `delegatecall()`.
 *
 * What is delegatecall?
 * ---------------------
 * `delegatecall` runs another contract's CODE while using:
 *   - the CALLER's storage
 *   - the CALLER's address (address(this))
 *   - the CALLER's balance
 *   - the original msg.sender / msg.value
 *
 * Contrast with `call`:
 *   call         → code runs in TARGET context (target storage)
 *   delegatecall → code runs in CALLER  context (caller storage)
 *
 * This is the foundation of proxy patterns (upgradeable contracts).
 *
 * STORAGE LAYOUT (must match DelegateCallLogic)
 * ---------------------------------------------
 * slot 0: implementation
 * slot 1: owner
 * slot 2: value
 * slot 3: lastUpdater
 * slot 4: counter
 * slot 5: message
 *
 * If the logic contract declares variables in a different order,
 * delegatecall will silently corrupt storage (storage collision).
 */
contract DelegateCallExample {
    // ---- Storage layout (MUST stay in sync with DelegateCallLogic) ----
    address public implementation; // slot 0
    address public owner;          // slot 1
    uint256 public value;          // slot 2
    address public lastUpdater;    // slot 3
    uint256 public counter;        // slot 4
    string  public message;        // slot 5

    // ============ Events ============
    event ImplementationUpdated(address indexed newImplementation);
    event DelegateCallSucceeded(address indexed target, bytes data, bytes returnData);
    event DelegateCallFailed(address indexed target, bytes data, bytes returnData);

    // ============ Custom Errors ============
    error DelegateCall__NotOwner();
    error DelegateCall__ZeroAddress();
    error DelegateCall__CallFailed(bytes returnData);
    error DelegateCall__NoImplementation();

    // ============ Modifiers ============
    modifier onlyOwner() {
        if (msg.sender != owner) revert DelegateCall__NotOwner();
        _;
    }

    // ============ Constructor ============
    constructor(address implementation_) {
        if (implementation_ == address(0)) revert DelegateCall__ZeroAddress();
        implementation = implementation_;
        owner = msg.sender;
    }

    // ============ Admin ============
    /**
     * @notice Update the logic contract address (owner only).
     * @dev In real proxies this is tightly controlled / timelocked.
     */
    function setImplementation(address newImplementation) external onlyOwner {
        if (newImplementation == address(0)) revert DelegateCall__ZeroAddress();
        implementation = newImplementation;
        emit ImplementationUpdated(newImplementation);
    }

    // ============================================================
    // Core: low-level delegatecall helpers
    // ============================================================

    /**
     * @notice Generic delegatecall to the current implementation.
     * @dev Only owner can trigger arbitrary delegatecalls for safety.
     *      Unrestricted delegatecall to a user-supplied address is extremely dangerous.
     */
    function execute(bytes calldata data)
        external
        onlyOwner
        returns (bool success, bytes memory returnData)
    {
        address impl = implementation;
        if (impl == address(0)) revert DelegateCall__NoImplementation();

        (success, returnData) = impl.delegatecall(data);

        if (success) {
            emit DelegateCallSucceeded(impl, data, returnData);
        } else {
            emit DelegateCallFailed(impl, data, returnData);
            revert DelegateCall__CallFailed(returnData);
        }
    }

    /**
     * @notice Same as execute but does not revert on failure (returns success flag).
     */
    function tryExecute(bytes calldata data)
        external
        onlyOwner
        returns (bool success, bytes memory returnData)
    {
        address impl = implementation;
        if (impl == address(0)) revert DelegateCall__NoImplementation();

        (success, returnData) = impl.delegatecall(data);

        if (success) {
            emit DelegateCallSucceeded(impl, data, returnData);
        } else {
            emit DelegateCallFailed(impl, data, returnData);
        }
    }

    // ============================================================
    // Convenience wrappers (encode selectors for common ops)
    // ============================================================

    /**
     * @notice delegatecall setValue(uint256) on the implementation.
     *         Writes into THIS contract's storage (slot 2).
     */
    function setValue(uint256 newValue) external onlyOwner {
        bytes memory data = abi.encodeWithSignature("setValue(uint256)", newValue);
        (bool success, bytes memory returnData) = implementation.delegatecall(data);
        if (!success) revert DelegateCall__CallFailed(returnData);
        emit DelegateCallSucceeded(implementation, data, returnData);
    }

    /**
     * @notice delegatecall increment() – increments THIS contract's counter.
     */
    function increment() external onlyOwner {
        bytes memory data = abi.encodeWithSignature("increment()");
        (bool success, bytes memory returnData) = implementation.delegatecall(data);
        if (!success) revert DelegateCall__CallFailed(returnData);
        emit DelegateCallSucceeded(implementation, data, returnData);
    }

    /**
     * @notice delegatecall setMessage(string).
     */
    function setMessage(string calldata newMessage) external onlyOwner {
        bytes memory data = abi.encodeWithSignature("setMessage(string)", newMessage);
        (bool success, bytes memory returnData) = implementation.delegatecall(data);
        if (!success) revert DelegateCall__CallFailed(returnData);
        emit DelegateCallSucceeded(implementation, data, returnData);
    }

    /**
     * @notice delegatecall getContext() and return (address(this), msg.sender, balance)
     *         as seen inside the logic code – proves context is the caller.
     */
    function getContextViaDelegate()
        external
        onlyOwner
        returns (address contextThis, address contextSender, uint256 contextBalance)
    {
        bytes memory data = abi.encodeWithSignature("getContext()");
        (bool success, bytes memory returnData) = implementation.delegatecall(data);
        if (!success) revert DelegateCall__CallFailed(returnData);

        (contextThis, contextSender, contextBalance) =
            abi.decode(returnData, (address, address, uint256));
    }

    /**
     * @notice Demonstrate a failing delegatecall (graceful).
     */
    function tryAlwaysRevert() external onlyOwner returns (bool success, bytes memory returnData) {
        bytes memory data = abi.encodeWithSignature("alwaysRevert()");
        (success, returnData) = implementation.delegatecall(data);
        if (success) {
            emit DelegateCallSucceeded(implementation, data, returnData);
        } else {
            emit DelegateCallFailed(implementation, data, returnData);
        }
    }

    // Accept ETH so balance demos work
    receive() external payable {}
}
