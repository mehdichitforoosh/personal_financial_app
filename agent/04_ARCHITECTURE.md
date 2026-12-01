# 04 --- Technical Architecture

## 1. Architectural goals

-   Offline-first and local-only for initial release.
-   Feature-oriented, modular Flutter codebase.
-   Testable domain rules independent of Flutter widgets and SQLite.
-   Clear boundaries between presentation, application, domain, and
    data.
-   Financial calculations deterministic and reusable.
-   Platform-specific capabilities isolated behind interfaces.
-   No monolithic screens or repository classes.

## 2. Recommended stack

  -----------------------------------------------------------------------
  Concern                             Recommendation
  ----------------------------------- -----------------------------------
  UI                                  Flutter

  State                               Riverpod

  Routing                             go_router

  Local persistence                   sqflite

  Charts                              fl_chart

  Typography                          google_fonts with bundled/fallback
                                      fonts considered for offline

  Localization                        Flutter gen-l10n / ARB

  Dates                               `intl` plus tested Jalali adapter

  Secure key storage                  flutter_secure_storage

  File paths                          path_provider

  OCR                                 adapter around on-device OCR SDK

  Image handling                      image package / platform image
                                      picker as needed

  Serialization                       json_serializable / freezed where
                                      useful

  Logging                             structured local debug logging;
                                      redact sensitive data
  -----------------------------------------------------------------------

Do not bind domain logic to a particular package. Wrap package-specific
behavior behind adapters.

## 3. Layered architecture

### Presentation

-   Screens, reusable widgets, controllers/notifiers, view state.
-   Reads providers and invokes application use cases.
-   No direct SQL and no financial business rules.

### Application

-   Use cases and orchestration.
-   Validates commands and coordinates repositories.
-   Examples: `CreateExpense`, `TransferFunds`, `CreateBudget`,
    `UpdateHoldingValuation`, `CreateBackup`.

### Domain

-   Entities, value objects, enums, domain services, repository
    contracts.
-   Pure Dart where practical.
-   Owns money, currency, ledger, budget, portfolio, and net-worth
    rules.

### Data

-   SQLite database, migrations, DAO/query helpers.
-   Repository implementations.
-   Mapping between database rows and domain models.
-   Import/export serialization.

### Platform / infrastructure

-   File picker, secure storage, biometric auth, OCR, notifications.
-   Android-only integrations behind platform interfaces.
-   No platform API calls from widgets or domain objects.

## 4. Suggested folder structure

``` text
lib/
  core/
    app/
      finance_app.dart
    routes/
      app_router.dart
    navigation/
      main_navigation_shell.dart
    theme/
      app_theme.dart
    localizations/
      app_strings.dart
      locale_controller.dart
    errors/
    result/
    money/
      money.dart
      currency.dart
      exchange_rate.dart
      money_formatter.dart
    dates/
      calendar_service.dart
      date_range.dart
    database/
      app_database.dart
      migration_runner.dart
      migrations/
    files/
    security/
    utils/
    widgets/
  features/
    dashboard/
      data/
      domain/
      providers/
      presentation/
        screens/
        widgets/
    accounts/
      data/
      domain/
      providers/
      presentation/
        widgets/
    transactions/
      data/
      domain/
      providers/
      presentation/
        widgets/
    categories/
      data/
      domain/
      presentation/
    budgets/
      data/
      domain/
      presentation/
    portfolio/
      data/
      domain/
      presentation/
    net_worth/
      data/
      domain/
      presentation/
    imports/
      data/
      domain/
      presentation/
    backup/
      data/
      domain/
      presentation/
    settings/
      data/
      domain/
      providers/
      presentation/
        widgets/
  l10n/
    app_en.arb
    app_fa.arb
```

Keep each feature internally modular. Avoid a single `services.dart`,
`database_helper.dart`, or giant screen file.

## 5. Repository pattern

Define repository interfaces in the domain layer and implementations in
the data layer.

Examples: - `AccountRepository` - `TransactionRepository` -
`CategoryRepository` - `BudgetRepository` - `AssetRepository` -
`HoldingRepository` - `ValuationRepository` - `ExchangeRateRepository` -
`NetWorthRepository` - `BackupRepository`

A repository should represent a domain collection or aggregate, not
simply expose arbitrary SQL methods.

Use focused query methods: - `watchAccounts()` - `getAccountById(id)` -
`createAccount(command)` - `getTransactions(filter, page)` -
`createExpense(command)` - `createTransfer(command)` -
`getBudgetSummary(period)` - `getPortfolioSummary(baseCurrency, asOf)`

Do not leak raw `Map<String, Object?>` outside the data layer.

## 6. Riverpod organization

-   Keep each feature's providers in that feature's `providers/` package.
-   Do not collect feature providers in a central app-level providers file.
-   Providers for repository implementations.
-   Providers for use cases.
-   Async providers/notifiers for screen state.
-   Keep form state local where possible.
-   Invalidate or refresh dependent providers after successful commands.
-   Prefer command use cases over widgets writing directly to
    repositories.
-   Avoid putting business calculations in `build()` methods.

## 7. Database strategy

-   SQLite schema version and ordered migrations.
-   Foreign keys enabled.
-   Transactions around every multi-row financial operation.
-   Use parameterized SQL.
-   Add indexes based on real query patterns.
-   Store timestamps consistently (UTC epoch or ISO-8601 UTC); convert
    only for display.
-   Store date-only financial dates in a canonical format where
    time-of-day is not meaningful.
-   Use stable UUIDs or another collision-safe identifier strategy.
-   Use soft archive for categories/accounts where history references
    them.
-   Use database constraints where they can enforce invariants.

Suggested indexes: - transactions(date_utc) - transactions(account_id,
date_utc) - transactions(category_id, date_utc) - transactions(source,
external_fingerprint) - ledger_entries(account_id, effective_at) -
holdings(asset_id) - valuations(asset_id, valued_at) -
exchange_rates(from_currency, to_currency, rate_date)

## 8. Financial operation boundary

All posting operations must be executed in one SQLite transaction: 1.
Validate command. 2. Insert/update transaction header. 3. Insert
transaction splits if any. 4. Insert corresponding ledger entries. 5.
Update import provenance/status if applicable. 6. Commit.

If any step fails, roll back everything.

For a transfer, insert the transfer record and both account movements
atomically.

Never update a balance independently without a corresponding financial
event. A cached balance may be maintained for performance but must be
rebuildable.

## 9. Import pipeline

Use a shared import pipeline regardless of input source:

``` text
Source adapter
  -> Raw import record
  -> Parser / extractor
  -> Normalized transaction candidate
  -> Validation
  -> Duplicate matching
  -> User review
  -> Posting use case
  -> Ledger + provenance
```

Source adapters: - Manual form - Receipt OCR - CSV statement - Android
SMS (only if approved) - Future bank/API integrations

The parser must not write directly to the transaction ledger.

## 10. Testing strategy

### Unit tests

-   Money arithmetic and currency conversion.
-   Rial/Toman display and conversion.
-   Split validation.
-   Transfer semantics.
-   Budget aggregation.
-   Holding quantity and valuation.
-   Net-worth calculations.
-   Import parsing and duplicate fingerprints.

### Repository tests

-   CRUD and query filters.
-   Foreign-key behavior.
-   Atomic rollback.
-   Migration upgrade paths.
-   Backup/restore round-trip.

### Widget tests

-   Add expense flow.
-   Transfer flow.
-   Budget setup.
-   RTL and LTR layouts.
-   Error and empty states.

### Integration tests

-   First-run setup.
-   Create account -\> expense -\> balance update.
-   Transfer -\> both balances update -\> cash flow unchanged.
-   Create holding -\> net-worth update.
-   Backup -\> clear/reinstall database -\> restore.

## 11. Performance and maintainability

-   Paginate transaction history.
-   Avoid loading all transactions for dashboard calculations.
-   Use aggregate SQL queries where appropriate.
-   Keep SQL in data-layer query/DAO classes.
-   Avoid unnecessary provider invalidation.
-   Keep reusable widgets small and focused.
-   Add golden/screenshot tests for critical RTL screens if practical.
-   Run formatter, analyzer, and tests in CI.

## 12. Future synchronization compatibility

Although sync is out of MVP: - Use stable record IDs. - Keep
`created_at` and `updated_at`. - Consider `deleted_at` for sync-aware
tombstones. - Keep import/source metadata. - Avoid relying on SQLite row
IDs as public identifiers. - Do not add premature conflict-resolution
complexity. - Document which records are user-authored versus
derived/cached.

Future sync requires a deliberate conflict model, encrypted
transport/storage, account identity, and deletion propagation. It must
not be bolted on by uploading the SQLite file blindly.
