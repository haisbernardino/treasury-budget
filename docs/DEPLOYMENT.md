# Deployment checklist

1. Compile with solc 0.8.20 or newer:

   solc --bin --abi TreasuryBudget.sol

2. Deploy with the treasury owner address as the constructor argument.
3. Authorize spenders with setSpender.
4. Create categories with setBudget.
5. Confirm left(cat) equals the intended limit.
6. Spend a small amount from a test category.
7. Check the Spent event and the updated left(cat) value.

## Operational notes

- The owner can replace a budget at any time.
- Replacing a budget resets the current-period spent amount.
- Clearing a budget disables spending but keeps the category index entry.
- Periods are fixed 30-day windows, not calendar months.
- Batch spends revert as a unit when any category fails.

## Verification

Run the compile helper after deployment changes:

python3 scripts/compile.py

The helper checks that left, setBudget, spend, and spendBatch are present in the emitted ABI.
