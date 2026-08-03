# ABI notes

TreasuryBudget exposes a compact ABI for treasury operations.

## Read calls

- `left(category)` returns the remaining amount for the current period.
- `spentOf(category)` returns the current-period spend.
- `budgetOf(category)` returns limit, spent, period, and active flag.
- `totalLeft()` sums remaining amounts across active categories.
- `categoryCount()` and `categoryAt(index)` walk the category index.

## Write calls

- `setBudget(category, limit)` is owner-only and resets current spend.
- `clearBudget(category)` is owner-only and disables the category.
- `setSpender(account, allowed)` is owner-only.
- `spend(category, amount)` requires an authorized spender.
- `spendBatch(categories, amounts)` requires matching array lengths.

## Events

- `BudgetSet` and `BudgetCleared` track category configuration.
- `Spent` records category, spender, amount, remaining, and period.
- `PeriodRolled` records the first spend in a new period.
- `BatchSpent` records the batch size and total spent.

## Errors

Custom errors are used for owner checks, spender checks, zero amounts, inactive categories, missing budgets, and insufficient remaining budget.
