# DelegateCallDemo – Solidity `delegatecall()` Tutorial (Foundry)

Educational Foundry project that shows how `delegatecall` works, why storage layout matters, and how it enables proxy / upgradeable patterns.

## Project Structure

```
DelegateCallDemo/
├── src/
│   ├── DelegateCallExample.sol   # Caller (proxy-like)
│   └── DelegateCallLogic.sol     # Implementation / logic
├── test/
│   └── DelegateCallExample.t.sol
├── script/
│   └── DeployDelegateCallExample.s.sol
├── foundry.toml
├── .env.example
└── README.md
```

## What is `delegatecall`? (Simple Explanation)

```solidity
(bool success, bytes memory returnData) = target.delegatecall(calldata);
```

- Runs **another contract's code**.
- But uses **this contract's storage**, **this contract's address**, and **this contract's balance**.
- `msg.sender` stays the original external caller.

### `call` vs `delegatecall`

| | `call` | `delegatecall` |
|---|--------|----------------|
| Code executed | Target's code | Target's code |
| Storage used | Target's storage | **Caller's storage** |
| `address(this)` | Target | **Caller** |
| `msg.sender` | Caller | Original sender |

### Why proxies use delegatecall

Users talk to a fixed **proxy** address. The proxy `delegatecall`s into a separate **implementation** contract. Upgrading = pointing the proxy at a new implementation. User balances and state stay in the proxy's storage.

## Storage Layout (Critical!)

Both contracts must declare state variables in the **same order / slots**:

```
slot 0: implementation   (caller only – reserved on logic)
slot 1: owner            (caller only – reserved on logic)
slot 2: value
slot 3: lastUpdater
slot 4: counter
slot 5: message
```

If the logic contract puts `value` in a different slot, `delegatecall` will write to the wrong variable on the caller → **storage collision** (can brick the contract or steal funds).

## Security Risks

1. **Storage collision** – mismatched layouts corrupt state.
2. **Arbitrary delegatecall** – never let users supply the target address freely.
3. **Malicious implementation** – a bad logic contract can rewrite any caller storage (including owner).
4. **Uninitialized implementation** – classic proxy vulnerability.
5. **Selector clashing** – function selectors on proxy vs implementation.

This demo:
- Restricts `execute` / state-changing helpers to `onlyOwner`.
- Keeps storage layouts intentionally aligned.
- Does **not** expose unrestricted user-controlled delegatecall targets.

## Build & Test

```bash
cd DelegateCallDemo
forge build
forge test
forge test -vvv
```

## Local Deployment (Anvil)

```bash
anvil

export PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
forge script script/DeployDelegateCallExample.s.sol:DeployDelegateCallExample \
  --rpc-url http://127.0.0.1:8545 --broadcast -vvvv
```

## Sepolia Deployment

```bash
cp .env.example .env
# fill PRIVATE_KEY, SEPOLIA_RPC_URL, ETHERSCAN_API_KEY
source .env

forge script script/DeployDelegateCallExample.s.sol:DeployDelegateCallExample \
  --rpc-url $SEPOLIA_RPC_URL --broadcast --verify \
  --etherscan-api-key $ETHERSCAN_API_KEY -vvvv
```

## License

MIT
