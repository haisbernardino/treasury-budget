# treasury-budget

TreasuryBudget is a single-file Solidity contract for monthly category budgets and spend tracking.

## Quick start

```sh
git clone https://github.com/haisbernardino/treasury-budget.git
cd treasury-budget
solc --bin --abi TreasuryBudget.sol
```

Compile through the helper when you want a quick ABI check:

```sh
python3 scripts/compile.py
```

```text
compiled TreasuryBudget.sol
checked ABI entries: left, setBudget, spend, spendBatch
```

## How it works

Each category stores a monthly limit, spent amount, and the 30-day period it belongs to.

- Periods are fixed 30-day windows derived from `block.timestamp`.
- A spend first rolls the category into the current period, clearing prior spend.
- The owner sets limits and authorizes spenders.
- Any spender can call `spend(cat, amount)` or `spendBatch(cats, amounts)`.
- `left(cat)` returns the remaining amount without changing state.

## Contract surface

| Function | Access | Purpose |
| --- | --- | --- |
| `setBudget(bytes32,uint128)` | owner | Create or replace a category limit |
| `clearBudget(bytes32)` | owner | Disable a category |
| `setSpender(address,bool)` | owner | Grant or revoke spending rights |
| `spend(bytes32,uint128)` | spender | Spend from one category |
| `spendBatch(bytes32[],uint128[])` | spender | Spend from several categories |
| `left(bytes32)` | anyone | Remaining amount in the current period |
| `budgetOf(bytes32)` | anyone | Limit, spent, period, and active flag |

## Output format

`solc --bin --abi` writes compiler metadata plus ABI JSON to stdout. The helper checks that the expected entry points are present:

```text
compiled TreasuryBudget.sol
checked ABI entries: left, setBudget, spend, spendBatch
```

## Development

```sh
solc --bin --abi TreasuryBudget.sol
python3 scripts/compile.py
```

The repository keeps the contract self-contained. There are no imports, package dependencies, or build scripts beyond `solc`.

## Limits and license

Budgets are monthly in fixed 30-day windows, not calendar months. Zero amounts, unknown categories, inactive categories, and overspending revert with custom errors. The contract is released under the MIT license.
