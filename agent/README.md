# Personal Finance & Wealth Manager

**Project documentation pack --- v1.0**\
**Target market:** Iran first, international-ready\
**Platforms:** Android and iOS\
**Product:** Combined personal finance, budgeting, and portfolio
management\
**Operating model:** Offline-first, local-only for the initial release\
**Primary language:** Persian (RTL), with English (LTR) support\
**Currency model:** Multi-currency, user-configurable base currency

## Purpose

This documentation defines a buildable product and technical foundation
for a privacy-focused personal finance application. The app combines
everyday money management with asset and investment portfolio tracking.

The product must remain useful without an account, internet connection,
cloud backend, or external financial integration. Optional capabilities
such as market prices, cloud backup, and synchronization may be added
later without changing the core domain model.

## Documents

  ----------------------------------------------------------------------------------
  Document                                       Purpose
  ---------------------------------------------- -----------------------------------
  `01_PRODUCT_SPECIFICATION.md`                  Vision, users, principles, modules,
                                                 workflows, requirements, acceptance
                                                 criteria

  `02_MVP_SCOPE.md`                              MVP boundary, release criteria,
                                                 exclusions, milestone plan

  `03_FEATURE_BACKLOG.md`                        Prioritized feature catalogue and
                                                 future roadmap

  `04_ARCHITECTURE.md`                           Flutter architecture, packages,
                                                 layers, folder structure, testing

  `05_DATA_MODEL_AND_FINANCIAL_RULES.md`         Entities, SQLite schema direction,
                                                 ledger rules, currency and
                                                 valuation logic

  `06_IMPLEMENTATION_GUIDE.md`                   Coding-agent instructions,
                                                 implementation sequence, definition
                                                 of done

  `07_PLATFORM_AND_INTEGRATION_CONSTRAINTS.md`   Android/iOS capabilities, SMS
                                                 policy risk, OCR, backup and
                                                 privacy
  ----------------------------------------------------------------------------------

## Product decisions already made

-   Iran is the first target market.
-   The product combines expense management and wealth/portfolio
    management.
-   Android and iOS are first-class platforms.
-   Planned transaction inputs include manual entry, bank SMS where
    permitted, and receipt scanning.
-   Data stays local in the initial product; cloud synchronization is
    not part of MVP.
-   Multiple currencies are supported, with a configurable
    reporting/base currency.
-   Persian/Jalali and RTL are first-class requirements, not later
    polish.
-   The app must be useful without network access.

## Important product and engineering principles

1.  **Local-first is a product promise.** Core flows must work in
    airplane mode.
2.  **Financial correctness beats convenience.** All balances and
    performance figures must be derived from recorded financial events
    and explicit valuation rules.
3.  **Never use binary floating-point for money.** Use integer minor
    units or a rigorously defined decimal representation.
4.  **Transfers are not income or expenses.** They move value between
    accounts.
5.  **Investment purchases are not consumption expenses.** They exchange
    cash for an asset.
6.  **Keep source data and user corrections.** Imported messages and OCR
    output must be reviewable and traceable.
7.  **Platform capabilities differ.** Do not promise SMS inbox access on
    iOS or assume Google Play will approve SMS permissions for Android.
8.  **No AI-generated financial arithmetic.** AI may explain results,
    but calculations must come from deterministic domain services and
    database queries.

## Recommended initial stack

-   Flutter / Dart
-   Riverpod
-   `sqflite`
-   `go_router`
-   `fl_chart`
-   `google_fonts`
-   `path_provider`
-   `flutter_secure_storage`
-   On-device OCR adapter (ML Kit or a validated alternative)
-   `intl` plus a tested Jalali calendar/date adapter
-   `freezed` / `json_serializable` where they simplify immutable models
    and serialization

Exact package versions must be selected and tested at project bootstrap;
do not copy stale version pins from this document.

## Suggested first implementation task

Create the Flutter project skeleton, theme and localization foundations,
SQLite database initialization/migrations, and a vertical slice for
creating an account and recording a basic expense. Do not start with
OCR, SMS, AI, or market-data integrations.
