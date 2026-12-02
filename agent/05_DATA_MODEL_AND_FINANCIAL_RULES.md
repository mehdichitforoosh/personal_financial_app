# 05 --- Data Model and Financial Rules

This document defines the minimum financial semantics that must be
agreed before implementation. Exact SQL types and migrations may evolve,
but the invariants must not.

## 1. Core principles

1.  Amounts are never stored as binary floating-point.
2.  A transaction has one transaction currency.
3.  An account has one currency.
4.  Cross-currency movements store both sides and the applied rate.
5.  Transfers are not income or expense.
6.  Investment purchases exchange cash for an asset; they are not
    consumption.
7.  Asset market value is distinct from acquisition cost.
8.  Net worth is assets minus liabilities.
9.  Historical valuations and exchange rates must be retained for
    historical reports.
10. Every imported transaction retains source provenance.
11. Derived balances can be rebuilt from opening balances and posted
    ledger movements.

## 2. Money representation

Use a `Money` value object: - `amountMinor`: integer - `currencyCode`:
string - `scale`: currency precision metadata or resolved from currency
definition

For common currencies, the minor unit scale follows the currency
definition. For Toman/Rial, define an explicit app convention and never
infer it from a display label.

For assets with fractional quantities (e.g. grams or share quantities),
store a positive scaled integer plus its scale (0 through 6). Parse
localized digits and separators into that representation with integer
arithmetic, reject values outside SQLite's signed 64-bit range, and do
not use `double` for quantities, money, or conversions. Quantity is
stored as entered; it is not multiplied by a unit price to produce a
valuation in this MVP.

All rounding must specify: - Precision - Rounding mode - Stage at which
rounding occurs

Dates are stored and queried using Gregorian `DateTime` values and
canonical Gregorian database dates. The selected display calendar never
changes persisted financial dates or reporting boundaries. The default
display and date picker use the Shamsi calendar; users may choose
Gregorian display in Settings.

## 3. Currency model

### `currencies`

-   `code` TEXT PRIMARY KEY
-   `name_fa` TEXT
-   `name_en` TEXT
-   `symbol` TEXT
-   `minor_unit_scale` INTEGER
-   `is_fiat` INTEGER
-   `is_active` INTEGER
-   `sort_order` INTEGER

Include standard currencies such as IRR, USD, EUR and user-defined units
where appropriate. Toman may be represented as an application-defined
currency/unit with a documented relationship to IRR; do not mislabel it
as a separate ISO currency.

### Rial/Toman rule

-   1 Toman = 10 Rial.
-   Store the original transaction amount and currency convention.
-   Conversion is explicit at entry/import boundaries.
-   Display preference must not mutate stored historical values.

### Account metadata and archive policy

- Account editing changes only the name and account type. Currency,
  opening balance, and opening-balance date are immutable through the
  MVP edit flow so existing ledger values cannot be reinterpreted.
- Account archival is soft: it removes the account from active account
  lists and transaction/transfer choices, while retaining the account,
  its opening-balance metadata, and all ledger/history records.
- New metadata edits and archive operations are accepted only for an
  existing, active account. Archiving does not delete or rewrite any
  financial event. Account detail/history remains readable for archived
  accounts.

### `exchange_rates`

-   `id` TEXT PRIMARY KEY
-   `from_currency` TEXT
-   `to_currency` TEXT
-   `rate_decimal` TEXT or exact scaled representation
-   `rate_date` TEXT
-   `source` TEXT (`manual`, `imported`, `provider`)
-   `created_at` TEXT

Store the rate as "one unit of from_currency equals X units of
to_currency." Store direction explicitly. Avoid relying on an inverse
rate unless calculated under a documented precision policy.

## 4. Main entities and tables

The following is a logical schema. Add constraints, indexes, and
migration details during implementation.

### `accounts`

-   `id`
-   `name`
-   `account_type`
-   `currency_code`
-   `opening_balance_minor`
-   `opening_balance_date`
-   `institution_name` nullable
-   `account_suffix` nullable
-   `icon_key` nullable
-   `color_key` nullable
-   `is_archived`
-   `created_at`
-   `updated_at`

### `transactions`

-   `id`
-   `transaction_type`
-   `status` (`draft`, `posted`, `voided`)
-   `occurred_at_utc`
-   `local_date`
-   `account_id` nullable for some future composite operations
-   `amount_minor`
-   `currency_code`
-   `payee`
-   `note`
-   `source` (`manual`, `ocr`, `csv`, `sms`, `recurring`, `system`)
-   `related_transaction_id` nullable
-   `transfer_id` nullable
-   `correction_of_transaction_id` nullable; links a replacement transaction
    to the posted transaction it corrects
-   `external_fingerprint` nullable
-   `created_at`
-   `updated_at`

### `transaction_splits`

-   `id`
-   `transaction_id`
-   `category_id`
-   `amount_minor`
-   `note` nullable

For MVP, split totals must equal the parent transaction amount exactly.
Every split amount is a positive integer number of minor units in the
parent transaction currency. A split expense has at least two splits;
category IDs cannot repeat, and every category must exist, be active, and
have type `expense`. The total is checked without floating-point
arithmetic or overflowing an SQLite integer. These checks are enforced
before persistence and in the transaction repository; every split row,
the transaction header, and the single expense ledger movement commit or
roll back together.

An unsplit expense and an income retain their single `category_id` on the
transaction header and have no split rows. A split expense has a null
header `category_id`; its allocations live only in `transaction_splits`.
Splits never create separate ledger movements. Activity displays the
localized “Split expense” label instead of implying a single category.

### `ledger_entries`

-   `id`
-   `transaction_id`
-   `account_id`
-   `entry_role`
-   `amount_minor_signed`
-   `currency_code`
-   `effective_at`
-   `created_at`

Use a consistent sign convention: positive increases the account's asset
balance; negative decreases it. Liability account semantics must be
explicitly handled rather than assumed to follow asset semantics.

The ledger is the source of truth for posted account movements. A
transaction header is the user-facing event; ledger entries are its
financial effect.

Posted income and expense transactions are corrected rather than edited in
place. A correction atomically adds inverse ledger entries to the original
transaction, marks its header `voided`, then inserts a new posted transaction
linked through `correction_of_transaction_id`. The original event and ledger
history remain available for audit. The MVP correction flow only supports
same-kind income/expense replacements; transfers and standalone voids are not
currently supported.

### `transfers`

-   `id`
-   `source_account_id`
-   `destination_account_id`
-   `source_amount_minor`
-   `source_currency_code`
-   `destination_amount_minor`
-   `destination_currency_code`
-   `exchange_rate_numerator` nullable
-   `exchange_rate_denominator` nullable
-   `fee_amount_minor` nullable
-   `fee_currency_code` nullable
-   `occurred_at_utc`
-   `note`
-   `created_at`

### `categories`

-   `id`
-   `name_fa`
-   `name_en`
-   `category_type` (`income`, `expense`)
-   `parent_id` nullable
-   `icon_key`
-   `color_key`
-   `is_system`
-   `is_archived`
-   `sort_order`

### Category management rules

- Built-in categories are read-only and are never renamed or archived.
- Custom categories require non-empty Persian and English names; names
  are trimmed before persistence.
- Active custom category names are unique within their income/expense
  type, case-insensitively in each language. Archived names may be reused.
- Custom categories may be edited or soft archived. Archival retains the
  category row and all transaction references; archived categories are
  excluded from new transaction and split choices.

### `tags`

-   `id`
-   `name`
-   `color_key`

### `transaction_tags`

-   `transaction_id`
-   `tag_id`

### `budgets`

-   `id`
-   `start_date` (first day of the Gregorian month)
-   `currency_code`
-   `total_limit_minor` nullable
-   `is_archived`
-   `created_at`
-   `updated_at`

### `budget_categories`

-   `id`
-   `budget_id`
-   `category_id`
-   `limit_minor`

Budgets are monthly in the MVP and use `start_date` as the Gregorian
first day of the month in canonical `YYYY-MM-DD` form. A budget may have
an optional overall cap and any number of independently configured
expense-category caps; at least one cap is required. Each configured cap
is a positive integer in the budget currency. Category assignments are
unique within a budget, must reference active expense categories when
saved, and do not have to sum to the overall cap or to each other.
Saving or editing a budget and its category caps is atomic.

Archiving is a soft archive. It preserves the budget and its category
limits and actuals for history. Archived and ended months remain visible
in the overview with an explicit status; archived budgets cannot be
edited. There is no budget rollover.

### `assets`

-   `id`
-   `name`
-   `asset_class`
-   `quantity_unit`
-   `valuation_currency_code`
-   `is_archived`
-   `created_at`
-   `updated_at`

### `holdings`

-   `id`
-   `asset_id`
-   `quantity_value` (positive scaled integer)
-   `quantity_scale`
-   `acquisition_cost_minor` nullable, exact minor units
-   `cost_currency_code` nullable
-   `acquired_at` nullable
-   `notes`
-   `created_at`
-   `updated_at`

### `asset_valuations`

-   `id`
-   `asset_id`
-   `total_value_minor`
-   `currency_code`
-   `valuation_date`
-   `valuation_source` (`manual`, `provider`, `statement`)
-   `notes`
-   `created_at`

MVP valuations are manual total values only: `total_value_minor` must be
positive and use the asset's configured valuation currency. Valuation
history is immutable and retained; use the latest dated valuation, never
average cost, for an asset's displayed value. A valuation update does not
post a cash-ledger movement. Market-provider and formula/unit-price
valuation methods are not implemented.

Asset class, quantity unit, and valuation currency become immutable once
the asset is created, so existing holdings and valuations cannot be
reinterpreted. The name remains editable. Assets are soft archived;
holdings and valuation history cannot be deleted through the app and
remain readable after archive.

There is no trade ledger, so acquisition cost is optional reference data
only. Do not calculate or claim realized/unrealized profit or loss,
average cost, investment performance, or cash effects from holdings.

### `goals` (optional MVP)

-   `id`
-   `name`
-   `target_amount_minor`
-   `currency_code`
-   `target_date`
-   `status`
-   `created_at`
-   `updated_at`

### `attachments`

-   `id`
-   `owner_type`
-   `owner_id`
-   `file_path`
-   `mime_type`
-   `file_size`
-   `sha256`
-   `created_at`

Store files in app-controlled storage. Database stores metadata and
relative paths, not large image blobs by default.

### `import_records`

-   `id`
-   `source_type`
-   `source_reference`
-   `raw_payload_path` nullable
-   `normalized_payload_json`
-   `parser_id`
-   `parser_version`
-   `confidence_decimal` nullable
-   `fingerprint`
-   `status` (`pending_review`, `accepted`, `rejected`,
    `duplicate_candidate`, `failed`)
-   `linked_transaction_id` nullable
-   `created_at`
-   `updated_at`

Avoid retaining full raw SMS text longer than necessary. Prefer storing
only the normalized fields and a redacted diagnostic when possible.

### `app_settings`

-   `key`
-   `value`
-   `updated_at`

Do not store encryption keys or secrets in this table.

## 5. Financial event rules

### Expense

-   Decreases the selected asset account.
-   Increases expense totals for the category/splits.
-   Does not directly alter portfolio holdings.
-   If split, sum of splits equals total.

### Income

-   Increases selected asset account.
-   Increases income totals for category.
-   Does not count transfers or investment sale proceeds as ordinary
    income unless explicitly categorized under a separate investment
    income model.

### Transfer

-   Decreases source account.
-   Increases destination account.
-   Does not change total net worth for same-currency transfer,
    excluding fees.
-   Does not count as income or expense.
-   A manual transfer requires two distinct active accounts and positive
    source and destination amounts. Its transfer record and posted event
    are linked to exactly two ledger movements: one negative source
    movement and one positive destination movement. These writes commit
    or roll back together.
-   Transfer events are excluded from income/expense activity and
    aggregates. Same-currency transfers require equal amounts and store
    no rate. For cross-currency transfers, the user enters both amounts
    explicitly; the app performs no conversion or rounding. It stores the
    exact reduced ratio of destination major units to source major units
    as numerator and denominator text, avoiding floating-point loss.
-   Any fee is recorded separately as an expense or fee event.

### Investment purchase

-   Decreases cash/investment cash account.
-   Increases asset holding quantity/cost basis.
-   Is not an expense in consumption reports.
-   Fees are recorded separately and included in cost basis or expensed
    according to a documented portfolio accounting policy.

### Investment sale

-   Decreases holding quantity.
-   Increases cash account.
-   Proceeds are not automatically treated as salary/ordinary income.
-   Realized gain requires cost-basis methodology; do not claim profit
    until that methodology is implemented.

### Valuation update

-   Changes estimated/market value, not quantity or historical cost.
-   Must record date, currency, and source.
-   A manual estimate must be labelled as an estimate.

### Loan received / repayment

-   Loan received increases cash and liability.
-   Principal repayment decreases cash and liability; interest is
    expense.
-   Do not model principal repayment as an ordinary expense.

## 6. Scoped asset summary and net-worth limitation

The MVP summary is a **scoped tracked-assets estimate**, not a complete
net-worth figure. It includes:

- The latest manual valuation per active asset on or before the requested
  date (or each asset's latest valuation for the current summary).
- Active account balances as additional tracked assets, derived from
  opening balances and ledger movements. Accounts currently have no
  liability/debt semantics.

Values are grouped by currency. Never sum or convert across currencies;
no base-currency conversion is performed. A date-scoped summary uses the
latest valuation dated on or before that date and derives account
balances through that date.

Liabilities are not modeled or tracked in this MVP. The UI must clearly
disclose that liabilities are missing/untracked and must not present the
summary as complete net worth or imply that liability total is zero.
Display the concept as “tracked assets; liabilities not tracked.”

The future complete formula, once liabilities and dated rates are
implemented, is:

`Net worth(T) = Σ assets valued at T in base currency − Σ liabilities valued at T in base currency`

Rules: - Define included accounts/assets/liabilities. - Convert each
amount using a selected rate valid for the valuation date. - Record rate
and valuation provenance used. - Do not use today's exchange rate to
silently rewrite historical net worth. - Exclude goals as separate
assets. - Avoid double-counting investment cash if it is already
included as an account.

Cross-currency conversion, liabilities, historical net-worth snapshots,
market prices, investment trades, and portfolio P&L are outside this
vertical slice and must not be implied by its screens or calculations.

## 7. Budget calculations

-   A monthly budget has exactly one currency. No cross-currency
    conversion is performed. Only posted expense transactions whose
    transaction currency exactly matches the budget currency are
    counted; other currencies are excluded until exchange rates are
    supported and the UI discloses this exclusion.
-   The period is the Gregorian calendar month represented by the local
    date range `[YYYY-MM-01, first day of next month)`. The date strings
    are compared with `transactions.local_date`; UTC timestamps do not
    redefine these boundaries. This includes year rollover and leap-day
    transactions without special cases.
-   Overall actual is the sum of each matching posted expense once.
    Transfers and income are excluded. Split expenses count their
    transaction amount once toward overall actual.
-   Category actuals use split allocations whenever split rows exist;
    otherwise they use the transaction's single `category_id`.
    Allocation rows do not create or multiply overall expense actuals.
-   The overall cap and category caps are independent views. Never add
    category caps to the overall cap, or category actuals to the overall
    actual. Show spent and remaining separately for each configured
    cap. An uncapped overall or category value is labelled “uncapped,”
    never represented as a zero cap.
-   There is no rollover. Each month's actuals and caps stand alone.

## 7.1 Dashboard monthly cash-flow summary

-   Dashboard income and expense totals include only posted `income` and
    `expense` transactions. Transfers are excluded.
-   The dashboard reports month-to-date using the local Gregorian
    calendar: include `transactions.local_date` from the first day of
    the current month through the current local date, using an inclusive
    start and an exclusive end at the next local date (capped at the
    first day of the next month). UTC timestamps do not define this
    reporting window, and future-dated transactions are excluded.
-   Totals are grouped by transaction currency. Never add amounts from
    different currencies or convert to the configured base currency
    without an applicable exchange rate and an explicit conversion
    policy. The dashboard labels the period as month-to-date and
    discloses that currencies are shown separately.
-   Dashboard budget progress uses the budget repository's monthly
    summaries for active budgets whose Gregorian `start_date` is the
    current month. Budget actuals retain the full-calendar-month
    `[start_date, first day of next month)` period defined above and
    remain limited to the exact budget currency.

## 8. Duplicate detection

Build a deterministic fingerprint from normalized fields, for example: -
Account identifier - Direction/type - Amount and currency - Transaction
date/time bucket - Merchant/reference if available

A fingerprint is a candidate matcher, not proof. Similar transactions
can legitimately occur twice. Always provide a review path and allow the
user to keep both.

## 9. Data integrity requirements

-   Use SQLite foreign keys.
-   Use unique IDs.
-   Wrap multi-record posting in SQL transactions.
-   Never partially post a transfer.
-   Never allow split totals to drift from the parent.
-   Use soft archive for referenced categories.
-   Keep immutable historical valuation records.
-   Rebuild cached balances from opening balances and ledger entries in
    tests.
-   Provide a diagnostic reconciliation tool for development and
    support.
