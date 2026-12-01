# 01 --- Product Specification

**Version:** 1.0\
**Status:** Approved product direction; detailed implementation to
follow

## 1. Product summary

Build an offline-first personal finance and wealth management
application for people who want one reliable view of their money,
liabilities, savings, and investments.

The product combines: - Everyday income and expense tracking. - Accounts
and cash-flow management. - Budgets and financial goals. - Personal
asset and investment portfolio tracking. - Net-worth reporting. -
Assisted transaction capture through manual entry, receipt OCR,
statement import, and Android SMS integration where legally and
store-policy permitted.

The app is not a bank, brokerage, payment processor, tax filing product,
or investment-advice service.

## 2. Target market and localization

### Primary market

Iranian consumers, with architecture suitable for international
expansion.

### Localization requirements

-   Persian language and complete RTL layouts.
-   English language and LTR layouts.
-   Jalali calendar as a first-class display option; Gregorian dates
    retained internally. Shamsi is the default display calendar and
    uses a Persian date picker; Gregorian display is an optional setting.
-   Toman and Rial support, with explicit conversion rules.
-   Multi-currency accounts, transactions, and assets.
-   Persian and Latin digits, configurable by user.
-   Persian-friendly number grouping and input.
-   Persian PDF/export support must be validated with appropriate fonts.
-   Category names, transaction labels, onboarding, errors, and
    accessibility labels localized.
-   No hard-coded Persian assumptions in domain logic.

### Currency defaults

The first-run experience may suggest IRR/Toman conventions for the Iran
market, but users must be able to choose a base currency. Store
ISO-style currency codes where applicable and support custom currency
definitions for instruments not represented by a standard currency code
(for example, local gold units).

Do not silently treat Rial and Toman as interchangeable. Conversion must
be explicit and consistent: 1 Toman = 10 Rial.

## 3. Product vision and value proposition

**Vision:** Give users a private, understandable, and accurate picture
of their complete financial life.

**Value proposition:** - Know how much money is available across
accounts. - Understand where income is spent. - See total assets,
liabilities, and net worth. - Track investment holdings and their
performance. - Reduce manual data entry through optional local
automation. - Keep financial information under the user's control.

## 4. Product principles

1.  Offline by default.
2.  Private by design.
3.  Simple daily interactions; powerful reports when needed.
4.  Clear separation between cash flow, asset acquisition, liability
    changes, and investment performance.
5.  Transparent estimates: distinguish live/official prices from
    user-entered estimates.
6.  Reversible and auditable user actions.
7.  Progressive disclosure: basic use should not require understanding
    accounting.
8.  Multi-currency correctness from the first database migration.
9.  No required sign-up.
10. No cloud dependency for core workflows.

## 5. Primary user groups

### Everyday money manager

Needs quick income/expense capture, account balances, categories, and
monthly reports.

### Saver and budget planner

Needs category budgets, goals, recurring bills, and savings progress.

### Investor / asset owner

Needs holdings for gold, local shares, funds, crypto, foreign currency,
property, vehicles, and custom assets.

### Privacy-conscious user

Wants local storage, offline operation, encrypted backup, and no
mandatory account.

## 6. Information architecture

Primary navigation: 1. Home 2. Activity 3. Portfolio 4. Budgets 5. More

The quick-add action should be globally accessible and offer: -
Expense - Income - Transfer - Investment transaction (contextual from
Portfolio) - Debt/loan transaction (future or expanded scope)

`More` contains: - Accounts - Categories - Goals - Reports - Recurring
rules - Imports - Backup and restore - Settings - Help and privacy
information

## 7. Functional modules

### 7.1 Dashboard

Display: - Net worth in selected base currency. - Total liquid
balance. - Income and expenses for selected period. - Savings amount and
savings rate where meaningful. - Portfolio value. - Budget progress. -
Recent transactions. - Net-worth trend.

Requirements: - User can choose reporting period. - User can
hide/reorder dashboard cards (post-MVP if needed). - Every aggregate
must disclose its period and base currency. - User can drill into the
underlying records. - Dashboard must load from local data without
network access.

### 7.2 Accounts

Account types: - Bank - Cash - Savings - E-wallet - Investment cash
account - Credit card / credit account - Other

Account fields: - Name - Type - Currency - Opening balance - Opening
balance date - Institution/label (optional) - Account/card suffix
(optional; never store full card credentials) - Icon and color -
Active/archived state - Notes

Requirements: - Accounts have one currency. - Transfers connect two
accounts and preserve currency details. - A transfer between different
currencies requires an explicit exchange rate and records both sides. -
Archived accounts remain available in history. - Balance is derived from
opening balance plus posted account movements; cached balance is
optional and must be rebuildable.

### 7.3 Transactions

Transaction kinds: - Income - Expense - Transfer - Refund - Adjustment
(restricted, explained, and audited) - Debt received / debt repayment
(later module) - Investment buy / sell / fee / dividend (portfolio
module)

Common fields: - Unique ID - Kind - Transaction date/time - Amount and
currency - Account - Category (where applicable) - Payee/merchant
(optional) - Note - Tags - Source (manual, SMS, OCR, CSV, statement,
recurring) - Attachment references - Created/updated timestamps - Import
provenance and confidence (where applicable)

Requirements: - Amount must be positive; direction is represented by
transaction kind and ledger entries. - Expenses and income may have
multiple category splits. - Split amounts must sum exactly to the
transaction total in the transaction currency. - Transfers are not
categorized as income or expense by default. - Refunds should optionally
link to the original expense. - Editing/deleting a posted transaction
must update derived balances and reports correctly. - Duplicate
detection must not silently discard a valid transaction. - Search by
amount, date, category, account, merchant, note, tag, and source.

### 7.4 Categories and tags

-   Built-in Persian and English category templates.
-   User-created categories and subcategories.
-   Income and expense category types.
-   Category icon/color.
-   Category archive, not destructive deletion when used.
-   Tags are cross-cutting labels and do not replace categories.
-   Category tree depth should be limited (recommended: two levels for
    usability).

### 7.5 Budgets

MVP: - Monthly overall budget. - Category budgets. - Actual vs planned
spending. - Progress indicators. - Over-budget state.

Later: - Weekly, annual, and custom periods. - Rollover. - Shared
budgets. - Budget alerts. - Forecasting.

Budget calculations must include posted expense allocations and linked
refunds according to documented policy. Transfers and investment
purchases are excluded from consumption budgets.

### 7.6 Portfolio and assets

The product supports two related concepts: - **Asset definition:** what
is being owned (e.g. a specific stock, gold type, property, currency). -
**Holding:** the quantity/value currently owned in a portfolio or
account.

Initial asset classes: - Gold and precious metals - Stocks - Funds /
ETFs - Cryptocurrency - Foreign currency - Real estate - Vehicles -
Custom assets

Asset attributes: - Name and class - Symbol/code (optional) - Quantity
unit - Currency of valuation - Valuation method - Price source (manual
in MVP) - Optional market identifier - Notes

Portfolio transaction types: - Buy - Sell - Fee - Dividend /
distribution - Deposit/withdrawal to investment cash (where modeled) -
Valuation adjustment for non-traded assets

MVP portfolio scope should be deliberately limited to manual holdings
and manual price/value updates. A full trading ledger,
realized/unrealized performance, and advanced corporate actions can be
phased in after the financial core is stable.

### 7.7 Net worth

Net worth = total assets − total liabilities, converted to the chosen
reporting currency using the selected valuation snapshots/rates.

MVP assets: - Cash/bank account balances. - Manually maintained asset
holdings. MVP liabilities: - Explicit loan/debt balances may be included
in a basic liability record; if liability management is deferred,
clearly label net worth as excluding liabilities.

Every net-worth snapshot must record: - Snapshot date/time - Base
currency - Applied exchange-rate identifiers or values - Asset valuation
sources - Included/excluded account and asset IDs

Do not rewrite historical snapshots when current prices change.

### 7.8 Goals

MVP may include simple savings goals if time permits: - Goal name -
Target amount and currency - Target date - Current progress (manual
contribution or linked savings account) - Status

A goal is a planning object, not an account. Do not double-count goal
progress as an asset.

### 7.9 Transaction capture and imports

Manual entry is mandatory.

Receipt OCR: - Capture or import image. - Run OCR locally where
supported. - Parse merchant, date, total, tax, and line items when
possible. - Show a review screen before saving. - Preserve the original
image as a local attachment. - OCR must never create a posted
transaction without user confirmation in MVP.

Statement import: - CSV first. - Column mapping and preview. - Duplicate
detection. - User confirms import. - PDF statement parsing is later and
format-specific.

Android SMS: - Treat as a separately gated integration. - Do not ship
SMS permissions until Play policy eligibility and approval path are
confirmed. - Never assume the app can be a default SMS app merely to
enable this feature. - Provide manual, OCR, and statement-import
fallbacks.

iOS: - No general SMS inbox access. - Keep shared import workflow and
parser abstractions, but do not expose an unavailable permission path.

### 7.10 Backup and restore

MVP: - User-initiated local backup to a user-selected location. -
Restore from backup with validation and confirmation. - Versioned backup
format. - Integrity check and migration support. - Optional backup
encryption should be implemented before public release if feasible; if
not, clearly warn and avoid describing unencrypted backups as secure.

No cloud synchronization in initial release.

## 8. Non-functional requirements

### Performance

-   Core screens should feel responsive on mid-range Android and iPhone
    devices.
-   Database queries must be indexed for transaction date, account,
    category, and source.
-   Large lists must use pagination or bounded queries.
-   OCR must not block the UI thread.
-   Dashboard aggregates should be cached only when cache invalidation
    is reliable.

### Reliability

-   Database migrations must be tested from every released schema
    version.
-   Financial operations must be atomic.
-   Interrupted writes must not leave one side of a transfer posted.
-   Restore must validate before replacing current data.
-   No silent data loss on parser failure.

### Security and privacy

-   No mandatory account or network calls.
-   No transmission of financial records by default.
-   Use platform secure storage for secrets/keys, not as the primary
    database.
-   Support app lock with biometrics/PIN.
-   Protect backups; explain key recovery limitations.
-   Minimize retention of raw SMS content and OCR intermediate text.
-   Do not include advertising or analytics SDKs that collect financial
    data without explicit product/legal review.

### Accessibility and UX

-   Dynamic text sizing.
-   Screen-reader labels.
-   Sufficient contrast.
-   Touch targets suitable for mobile.
-   RTL mirroring tested across all screens.
-   Color must not be the only indication of income/expense status.

## 9. MVP acceptance criteria

The MVP is acceptable when a user can: 1. Start using the app without
registration or internet. 2. Choose Persian or English and a base
currency. 3. Create bank, cash, and savings accounts. 4. Record income,
expense, and transfer transactions. 5. Split an expense across
categories. 6. View correct account balances and transaction history. 7.
Set monthly and category budgets and see actual spending. 8. Create
manual asset holdings and update their valuations. 9. View a basic
net-worth summary with clear inclusion rules. 10. Search and filter
transactions. 11. Back up and restore their local data. 12. Use the app
in RTL and LTR. 13. Complete all core workflows with the device offline.

## 10. Explicit non-goals

-   Online banking login or credential storage.
-   Payment initiation.
-   Brokerage trading.
-   Tax advice or filing.
-   Investment recommendations.
-   Automatic price feeds in MVP.
-   Mandatory cloud accounts.
-   Cross-device synchronization in MVP.
-   AI-generated financial calculations.
-   General SMS inbox reading on iOS.
