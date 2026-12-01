# 02 --- MVP Scope and Release Plan

## 1. MVP objective

Deliver a dependable offline-first personal finance app that users can
use every day for basic cash-flow management while also establishing the
correct foundation for wealth and portfolio tracking.

The MVP should prove: - Users can enter and understand their daily
finances. - Account balances and transfers are correct. - Multiple
currencies are supported without ambiguous conversions. - Users can
record a simple asset portfolio. - Local data is reliable and
recoverable.

## 2. MVP feature scope

### P0 --- Must ship

  -----------------------------------------------------------------------
  Area                                Included
  ----------------------------------- -----------------------------------
  App foundation                      Flutter app, navigation, theme,
                                      localization

  Localization                        Persian RTL and English LTR

  Currency                            Multi-currency data model and
                                      configurable base currency

  Database                            SQLite, migrations, repositories

  Accounts                            Bank, cash, savings, e-wallet

  Transactions                        Income, expense, transfer

  Categories                          Built-in and custom categories

  Splits                              Multiple category allocations for
                                      an expense

  Dashboard                           Balances, monthly income/expense,
                                      recent transactions

  Activity                            Search, filters, date grouping

  Budgets                             Monthly and category budgets

  Portfolio                           Manual asset definitions, holdings,
                                      and valuation updates

  Net worth                           Basic assets minus liabilities,
                                      with clear scope

  Backup                              Local export and restore with
                                      schema version

  Quality                             Unit, repository, and core flow
                                      tests
  -----------------------------------------------------------------------

### P1 --- Include if schedule allows

-   Simple savings goals.
-   Receipt image attachment without OCR.
-   On-device OCR proof of concept behind a feature flag.
-   CSV import with preview and duplicate review.
-   App lock using biometrics.
-   Export selected reports to CSV.

### P2 --- Post-MVP

-   Full OCR receipt parser and line-item extraction.
-   Android bank SMS capture, only after policy feasibility review.
-   PDF statement import.
-   Advanced investment trade ledger and performance.
-   Historical net-worth snapshots.
-   Gold-specific units and valuation helpers.
-   Recurring transaction automation.
-   Subscription detection.
-   Advanced reports and charts.
-   Local AI assistant.
-   Market price integrations.
-   Cloud backup and sync.

## 3. MVP screens

1.  Onboarding / first-run setup
2.  Home dashboard
3.  Transaction list
4.  Add/edit transaction
5.  Account list
6.  Add/edit account
7.  Account detail and history
8.  Category management
9.  Budget overview
10. Add/edit budget
11. Portfolio overview
12. Asset/holding detail
13. Add/edit holding and valuation
14. Net-worth detail
15. Backup and restore
16. Settings and localization

Avoid building every possible settings screen before the main financial
flows work.

## 4. MVP workflows

### First launch

The app currently starts with Persian, Shamsi, and IRR defaults and
lands on the dashboard. Language, calendar, theme, and base currency can
be changed later in Settings. A guided first-run setup and sample/demo
mode are not implemented.

### Record an expense

1.  Tap quick-add expense.
2.  Enter amount and currency.
3.  Select account.
4.  Select category.
5.  Optionally enter merchant/note/date.
6.  Save.
7.  Account balance and reports update immediately.

### Transfer between accounts

1.  Select source and destination accounts.
2.  Enter source amount.
3.  If currencies differ, enter/confirm exchange rate and destination
    amount.
4.  Review both sides.
5.  Save as one atomic transfer.
6.  Both account balances update; income/expense reports do not.

### Create a budget

1.  Choose period (monthly for MVP).
2.  Enter total budget or category budgets.
3.  View spent and remaining amounts.
4.  Drill into matching expenses.

### Add a portfolio holding

1.  Create/select asset.
2.  Enter quantity and unit.
3.  Enter acquisition cost and valuation currency.
4.  Enter current/manual valuation.
5.  View holding value and its contribution to net worth.

### Backup and restore

1.  Choose export location through platform file picker.
2.  Generate versioned backup.
3.  Validate backup checksum/metadata.
4.  Restore only after explicit confirmation.
5.  Test restore on a separate database before replacing current data.

## 5. Release gates

### Functional gate

-   All P0 acceptance criteria pass.
-   No critical or high-severity financial calculation defects.
-   Transfer and split operations are atomic.
-   Multi-currency calculations have test coverage.

### Data gate

-   Fresh install database creation works.
-   Upgrade migrations work from every prior schema version.
-   Backup/restore round-trip tests pass.
-   Restore rejects corrupt or unsupported backups safely.

### Platform gate

-   Android and iOS builds succeed.
-   RTL/LTR tested on both platforms.
-   App remains usable in airplane mode.
-   Platform-specific integrations are feature-gated.

### Privacy gate

-   Privacy policy and in-app disclosures prepared.
-   No unnecessary sensitive permissions.
-   No financial data sent to third parties by default.
-   Backup encryption and recovery behavior documented.

## 6. Suggested delivery sequence

Work in vertical slices rather than building all database tables first.

### Milestone 1 --- Foundation

-   Project structure, linting, theme, localization.
-   SQLite initialization and migration runner.
-   Account creation.
-   Basic repository tests.

### Milestone 2 --- Cash flow

-   Income/expense models and use cases.
-   Add/edit transaction UI.
-   Account balance calculation.
-   Transaction list and detail.

### Milestone 3 --- Financial correctness

-   Transfers.
-   Split transactions.
-   Refund handling.
-   Multi-currency amount and exchange-rate rules.
-   Reconciliation tests.

### Milestone 4 --- Planning

-   Categories.
-   Monthly budgets.
-   Dashboard summaries and basic charts.

### Milestone 5 --- Wealth

-   Asset definitions and holdings.
-   Manual valuations.
-   Net-worth calculation.
-   Clear estimated-value labels.

### Milestone 6 --- Reliability and release

-   Backup/restore.
-   Search/filter polish.
-   Accessibility and RTL audit.
-   Performance tests.
-   Release candidate and data migration tests.

## 7. What not to put in MVP

Do not delay the MVP for: - Cloud sync. - AI assistant. - Automatic
stock/crypto prices. - Bank APIs. - Full PDF parsing. - Advanced
investment return methodology. - Family accounts. - Subscription
detection. - A complicated double-entry accounting UI.

The internal ledger can be structured to support correct accounting
without exposing accounting complexity to users.
