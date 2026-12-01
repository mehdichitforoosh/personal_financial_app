# My Finance

An offline-first personal finance app for Android and iOS, built with
Flutter. Persian/RTL and English/LTR are first-class; financial values
are stored as integers in currency minor units.

## Current foundation

- Versioned local SQLite schema for currencies, accounts, categories,
  transactions, ledger entries, and persisted app preferences.
- Account creation and balance display, with account balances derived
  from opening balance plus ledger movements.
- Manual income/expense capture with category validation and atomic
  transaction-plus-ledger posting; recent activity appears on the home
  dashboard.
- Four persistent navigation destinations: Home, Activity, Accounts,
  and More. More is the feature hub for settings and upcoming modules.
- Settings for persistent theme (system/light/dark), language, and base
  currency.
- Persian and English app shell with RTL/LTR switching. Reusable account
  and dashboard widgets are organized under feature presentation folders.
- Rial and Toman are distinct units; the seed currency definition
  records that 1 Toman equals 10 Rial.
- USD/EUR account entry uses exact minor-unit parsing. Changing the base
  currency sets defaults for new accounts; exchange-rate conversion and
  cross-currency reports are not implemented yet.

## Run locally

```shell
flutter pub get
flutter run
```

Run static analysis and tests with:

```shell
flutter analyze
flutter test
```

This is an early vertical slice, not the complete MVP. Transfers,
budgets, portfolio valuations, and backup remain to be implemented.
