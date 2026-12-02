# 06 --- Implementation Guide for the Coding Agent

## 1. Role and objective

Implement the Personal Finance & Wealth Manager as a maintainable
Flutter application using the approved product and architecture
documents.

Prioritize correctness, modularity, offline operation, and testability.
Do not attempt to implement the entire roadmap in one pass.

Read these documents first: 1. `01_PRODUCT_SPECIFICATION.md` 2.
`02_MVP_SCOPE.md` 3. `04_ARCHITECTURE.md` 4.
`05_DATA_MODEL_AND_FINANCIAL_RULES.md` 5.
`07_PLATFORM_AND_INTEGRATION_CONSTRAINTS.md`

If implementation choices conflict, financial rules and product
requirements take precedence over UI convenience.

## 2. Non-negotiable coding rules

-   Use clean, maintainable, feature-oriented architecture.
-   Split widgets into separate files where practical.
-   Avoid monolithic screens and giant utility/service files.
-   Keep domain rules out of widgets.
-   Widgets must not execute SQL.
-   Use repositories and use cases.
-   Use Riverpod consistently for dependency injection and screen state.
-   Use go_router for navigation.
-   Use sqflite behind a database abstraction.
-   Add migrations from the beginning.
-   Use parameterized SQL.
-   Do not use `double` for money.
-   Do not hard-code currency conversion or calendar formatting in
    widgets.
-   Do not call network services from core flows.
-   Do not add SMS permissions before policy feasibility is approved.
-   Do not silently post OCR/import candidates.
-   Write tests alongside financial features.

## 3. Build in vertical slices

### Step 0 --- Project bootstrap

Tasks: - Create Flutter project for Android and iOS. - Configure linting
and formatting. - Add dependencies only when needed. - Set up
localization ARB files for Persian and English. - Configure app theme
and light/dark mode. - Configure go_router. - Add Riverpod root scope. -
Create initial folder structure.

Deliverable: - App launches on Android and iOS. - Language switch
works. - RTL/LTR layout direction changes correctly. - No database or
feature logic yet.

### Step 1 --- Core primitives

Implement: - `Currency` model. - `Money` value object using exact
integer/decimal arithmetic. - Rial/Toman conversion helper. -
Exchange-rate model. - Date/calendar abstraction. - Result/error
types. - ID generator abstraction.

Tests: - Addition/subtraction with same currency. - Reject invalid
mixed-currency arithmetic. - Explicit Rial/Toman conversion. - Rounding
behavior. - Persian/Latin digit formatting. - Jalali/Gregorian display
conversion.

### Step 2 --- SQLite foundation

Implement: - Database open/close lifecycle. - Foreign-key enforcement. -
Schema version. - Migration runner. - First migration for currencies,
accounts, categories, transactions, ledger entries. - DAO/query
classes. - Repository contracts and implementations.

Tests: - Fresh database initialization. - Migration upgrade. -
Foreign-key constraints. - Repository CRUD. - Database reopen
persistence.

### Step 3 --- Accounts vertical slice

Implement: - Account entity/value objects. - Account repository. -
Create/edit/archive use cases. - Account list, form, detail. - Opening
balance handling. - Derived account balance query.

Tests: - Create account. - Opening balance. - Archive behavior. -
Balance rebuild from ledger.

### Step 4 --- Transactions vertical slice

Implement in order: 1. Expense. 2. Income. 3. Transfer. 4. Split
expense. 5. Refund.

For every command: - Validate input. - Use one database transaction. -
Insert transaction event and ledger effects. - Refresh relevant
providers. - Return a typed result.

Tests: - Expense reduces asset account. - Income increases asset
account. - Transfer changes both accounts and not income/expense. -
Split amounts equal parent. - Failed transfer rolls back both sides. -
Refund behavior matches documented policy.

For cross-currency transfers, collect explicit source and destination
amounts; do not convert or round either amount. Persist the exact reduced
destination-major/source-major ratio as numerator and denominator text.
Correct posted income or expense events through an atomic reversal and linked
replacement, retaining the original event for audit. Transfer correction and
standalone void workflows are out of MVP scope.

### Step 5 --- Categories, budgets, dashboard

Implement: - Default localized categories. - Category management. -
Monthly budgets. - Category budget allocations. - SQL aggregate
queries. - Dashboard view models. - fl_chart visualizations.

Tests: - Expense splits aggregate correctly. - Transfers excluded. -
Investment transactions excluded. - Date boundaries work in selected
time zone/calendar.

The dashboard shows month-to-date income, expense, net cash flow, a daily
bar chart, and an expandable expense-category pie chart. The Reports screen
provides daily, weekly, monthly, yearly, and custom date ranges, with cash-flow
charts, expense-category breakdowns, transaction counts, and savings-rate
indicators. Reports keep currencies separate and exclude transfers and
voided transaction events; split expenses are attributed to their categories.

### Step 6 --- Portfolio foundation

Implement: - Asset class definitions. - Asset repository. - Holdings. -
Manual valuation history. - Portfolio summary. - Net-worth calculation
with clear inclusion rules.

For MVP, do not claim realized/unrealized profit unless acquisition-cost
and trade accounting are fully implemented and tested.

### Step 7 --- Backup and restore

Implement: - Versioned backup format. - Database export. - Attachment
manifest and file copying. - Integrity checks. - Restore
preview/confirmation. - Restore into temporary database, validate, then
replace. - Encryption before public release or a clearly disclosed
restricted beta.

Current backup implementation: version 1 exports all current SQLite
tables into a user-selected `.pfa` file, protected with AES-256-GCM and
PBKDF2-HMAC-SHA256 using a user-entered passphrase. Restore validates
the authenticated archive and its schema in a separate in-memory
database before atomically replacing live table data. The current schema
version must match; automatic migration of older backup archives is not
implemented. Receipt images and other attachments are explicitly
omitted. Losing the passphrase makes the backup unrecoverable. This
protects exported backup files only; it does not encrypt the live
database or provide cloud backup/sync.

Tests: - Backup/restore round trip. - Corrupt archive rejection. -
Unsupported version rejection. - Missing attachment handling. -
Migration after restore.

### Step 8 --- Capture/import foundations

Implement a shared import review model and CSV import first. Then add
receipt OCR behind an adapter: - Image input. - On-device text
recognition. - Normalized candidate. - Review/edit screen. - User
confirmation before posting.

Do not let OCR write directly to the ledger.

SMS: - First produce a technical/policy feasibility note. - Keep
platform interface and parser contracts separate. - Do not add
restricted permissions to the manifest until release/legal policy review
confirms the path.

## 4. UI implementation guidance

-   Prefer small widgets with one responsibility.
-   Extract repeated account, amount, category, and transaction rows.
-   Use responsive layouts for different phone sizes.
-   Use safe-area-aware layouts.
-   Make Persian RTL a tested layout, not merely a locale setting.
-   Use Shamsi dates and the Persian date picker by default, with the
    user's calendar preference applied consistently; keep stored dates
    Gregorian.
-   Keep amount entry fast and ergonomic.
-   Use explicit currency labels beside amounts.
-   Avoid ambiguous red/green-only meaning.
-   Every list needs loading, empty, error, and populated states.
-   Every form needs validation and save feedback.
-   Destructive actions require confirmation.
-   Use accessible semantics and touch targets.

## 5. Suggested domain use cases

Accounts: - `CreateAccount` - `UpdateAccount` - `ArchiveAccount` -
`GetAccountBalance` - `GetAccountHistory`

Transactions: - `CreateExpense` - `CreateIncome` - `CreateTransfer` -
`CreateSplitExpense` - `CreateRefund` - `UpdateTransaction` -
`VoidTransaction` - `SearchTransactions`

Budgets: - `CreateBudget` - `UpdateBudget` - `GetBudgetSummary`

Portfolio: - `CreateAsset` - `CreateHolding` - `UpdateHolding` -
`AddAssetValuation` - `GetPortfolioSummary` - `GetNetWorth`

Backup/import: - `CreateBackup` - `ValidateBackup` - `RestoreBackup` -
`ParseCsvStatement` - `CreateImportCandidate` - `ConfirmImportCandidate`

## 6. Definition of done for every feature

A feature is not complete until: - Domain behavior is documented. - UI
is implemented with loading/empty/error states. - Repository and
use-case boundaries are respected. - Unit tests cover business rules. -
Database tests cover persistence and rollback. - Localization keys exist
in both Persian and English. - RTL and LTR are checked. - No network is
required for core behavior. - Analyzer and formatter pass. - No
sensitive data is written to logs. - The feature's acceptance criteria
are demonstrably met.

## 7. Coding-agent workflow

For each milestone: 1. Inspect the existing repository before changing
files. 2. Summarize the current structure and relevant constraints. 3.
Propose a small implementation plan. 4. Implement one vertical slice at
a time. 5. Run formatter, analyzer, and tests. 6. Report files changed
and tests executed. 7. Identify unresolved assumptions; do not silently
invent financial rules. 8. Update documentation when behavior or schema
changes.

Do not overwrite existing project conventions without explaining why. Do
not generate a huge initial code dump. Prefer incremental, compilable
changes.
