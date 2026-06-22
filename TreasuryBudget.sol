// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title TreasuryBudget
/// @notice Tracks monthly category budgets and authorized spending.
/// @dev Periods are fixed 30-day windows measured from the Unix epoch.
contract TreasuryBudget {
    struct CategoryBudget {
        uint128 monthlyLimit;
        uint128 spent;
        uint64 period;
        bool active;
    }

    uint256 public constant PERIOD_SECONDS = 30 days;

    address public owner;

    mapping(address => bool) public spenders;
    mapping(bytes32 => CategoryBudget) private _budgets;
    mapping(bytes32 => bool) private _known;
    bytes32[] private _categories;

    event OwnerTransferred(address indexed previousOwner, address indexed newOwner);
    event SpenderUpdated(address indexed account, bool allowed);
    event BudgetSet(bytes32 indexed category, uint128 monthlyLimit, uint64 period);
    event BudgetCleared(bytes32 indexed category);
    event PeriodRolled(bytes32 indexed category, uint64 previousPeriod, uint64 newPeriod);
    event Spent(bytes32 indexed category, address indexed spender, uint128 amount, uint128 remaining, uint64 period);
    event BatchSpent(address indexed spender, uint256 categories, uint256 total);

    error NotOwner(address caller);
    error NotSpender(address caller);
    error InvalidAddress();
    error InvalidCategory();
    error InvalidAmount();
    error InvalidLimit();
    error InactiveCategory(bytes32 category);
    error InsufficientBudget(bytes32 category, uint128 remaining, uint128 requested);
    error LengthMismatch();
    error EmptyBatch();

    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert InvalidAddress();
        owner = initialOwner;
        emit OwnerTransferred(address(0), initialOwner);
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        _;
    }

    modifier onlySpender() {
        if (msg.sender != owner && !spenders[msg.sender]) revert NotSpender(msg.sender);
        _;
    }

    /// @notice Transfers owner control to a new address.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert InvalidAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnerTransferred(previous, newOwner);
    }

    /// @notice Allows or blocks an address from spending from active budgets.
    function setSpender(address account, bool allowed) external onlyOwner {
        if (account == address(0)) revert InvalidAddress();
        spenders[account] = allowed;
        emit SpenderUpdated(account, allowed);
    }

    /// @notice Creates or replaces a monthly limit for a category.
    /// @dev Setting a budget resets the current-period spend counter.
    function setBudget(bytes32 category, uint128 monthlyLimit) external onlyOwner {
        if (category == bytes32(0)) revert InvalidCategory();
        if (monthlyLimit == 0) revert InvalidLimit();
        uint64 period = currentPeriod();
        _budgets[category] = CategoryBudget({
            monthlyLimit: monthlyLimit,
            spent: 0,
            period: period,
            active: true
        });
        if (!_known[category]) {
            _known[category] = true;
            _categories.push(category);
        }
        emit BudgetSet(category, monthlyLimit, period);
    }

    /// @notice Disables a category while keeping it in the category index.
    function clearBudget(bytes32 category) external onlyOwner {
        if (!_known[category]) revert InactiveCategory(category);
        delete _budgets[category];
        emit BudgetCleared(category);
    }

    /// @notice Spends from a category and returns the remaining monthly amount.
    /// @dev Rolls the category into the current period before applying the spend.
    function spend(bytes32 category, uint128 amount) public onlySpender returns (uint128 remaining) {
        if (amount == 0) revert InvalidAmount();
        CategoryBudget storage budget = _budgets[category];
        if (!budget.active) revert InactiveCategory(category);
        uint64 period = currentPeriod();
        if (budget.period != period) {
            uint64 previous = budget.period;
            budget.spent = 0;
            budget.period = period;
            emit PeriodRolled(category, previous, period);
        }
        uint128 available = budget.monthlyLimit - budget.spent;
        if (amount > available) revert InsufficientBudget(category, available, amount);
        budget.spent += amount;
        remaining = budget.monthlyLimit - budget.spent;
        emit Spent(category, msg.sender, amount, remaining, period);
    }

    /// @notice Spends from several categories in one transaction.
    /// @dev Reverts as a unit if any category is missing or short on funds.
    function spendBatch(bytes32[] calldata categories, uint128[] calldata amounts)
        external
        onlySpender
        returns (uint256 total)
    {
        if (categories.length != amounts.length) revert LengthMismatch();
        if (categories.length == 0) revert EmptyBatch();
        for (uint256 i = 0; i < categories.length; i++) {
            spend(categories[i], amounts[i]);
            total += amounts[i];
        }
        emit BatchSpent(msg.sender, categories.length, total);
    }

    /// @notice Returns the remaining budget for a category in the current period.
    function left(bytes32 category) external view returns (uint128) {
        CategoryBudget storage budget = _budgets[category];
        if (!budget.active) return 0;
        if (budget.period != currentPeriod()) return budget.monthlyLimit;
        return budget.monthlyLimit - budget.spent;
    }

    /// @notice Returns the amount spent in the current period.
    function spentOf(bytes32 category) external view returns (uint128) {
        CategoryBudget storage budget = _budgets[category];
        if (!budget.active) return 0;
        if (budget.period != currentPeriod()) return 0;
        return budget.spent;
    }

    /// @notice Returns the stored limit, spent amount, period, and active flag.
    function budgetOf(bytes32 category)
        external
        view
        returns (uint128 monthlyLimit, uint128 spent, uint64 period, bool active)
    {
        CategoryBudget storage budget = _budgets[category];
        if (!budget.active) return (0, 0, 0, false);
        uint64 current = currentPeriod();
        if (budget.period != current) return (budget.monthlyLimit, 0, current, true);
        return (budget.monthlyLimit, budget.spent, budget.period, true);
    }

    /// @notice Sums remaining amounts across every active category.
    function totalLeft() external view returns (uint256 total) {
        uint64 current = currentPeriod();
        for (uint256 i = 0; i < _categories.length; i++) {
            CategoryBudget storage budget = _budgets[_categories[i]];
            if (!budget.active) continue;
            if (budget.period == current) {
                total += budget.monthlyLimit - budget.spent;
            } else {
                total += budget.monthlyLimit;
            }
        }
    }

    /// @notice Returns the number of categories ever registered.
    function categoryCount() external view returns (uint256) {
        return _categories.length;
    }

    /// @notice Returns a category identifier by index.
    function categoryAt(uint256 index) external view returns (bytes32) {
        return _categories[index];
    }

    /// @notice Converts a timestamp into a 30-day period number.
    function periodOf(uint256 timestamp) public pure returns (uint64) {
        return uint64(timestamp / PERIOD_SECONDS);
    }

    /// @notice Returns the period number for the current block timestamp.
    function currentPeriod() public view returns (uint64) {
        return periodOf(block.timestamp);
    }
}
