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

For assets with fractional quantities (e.g. grams or share quantities),
use a decimal representation with defined precision. Do not use `double`
for financial persistence or calculations. Consider scaled integers or a
decimal library with explicit rounding rules.

All rounding must specify: - Precision - Rounding mode - Stage at which
rounding occurs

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

### `transfers`

-   `id`
-   `source_account_id`
-   `destination_account_id`
-   `source_amount_minor`
-   `source_currency_code`
-   `destination_amount_minor`
-   `destination_currency_code`
-   `exchange_rate_id` nullable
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

### `tags`

-   `id`
-   `name`
-   `color_key`

### `transaction_tags`

-   `transaction_id`
-   `tag_id`

### `budgets`

-   `id`
-   `name`
-   `period_type` (`monthly` in MVP)
-   `start_date`
-   `end_date` nullable
-   `currency_code`
-   `total_limit_minor` nullable
-   `is_active`
-   `created_at`
-   `updated_at`

### `budget_categories`

-   `id`
-   `budget_id`
-   `category_id`
-   `limit_minor`

Define whether a budget has an overall cap, category caps, or both.
Avoid accidentally summing category limits twice in dashboard totals.

### `assets`

-   `id`
-   `name`
-   `asset_class`
-   `symbol` nullable
-   `quantity_unit`
-   `valuation_currency_code`
-   `valuation_method` (`manual`, `market_provider`, `formula`)
-   `is_archived`
-   `created_at`
-   `updated_at`

### `holdings`

-   `id`
-   `asset_id`
-   `portfolio_account_id` nullable
-   `quantity_decimal`
-   `quantity_scale`
-   `average_cost_minor` nullable
-   `cost_currency_code` nullable
-   `acquired_at` nullable
-   `notes`
-   `created_at`
-   `updated_at`

### `asset_valuations`

-   `id`
-   `asset_id`
-   `quantity_decimal` nullable
-   `unit_price_decimal` nullable
-   `total_value_minor`
-   `currency_code`
-   `valuation_date`
-   `valuation_source` (`manual`, `provider`, `statement`)
-   `notes`
-   `created_at`

For real estate and vehicles, total estimated value may be entered
directly. For traded assets, unit price multiplied by quantity may be
used. Do not conflate these valuation models.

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
-   A manual MVP transfer requires two distinct active accounts with
    the same currency and a positive amount. Its transfer record and
    posted event are linked to exactly two ledger movements: one
    negative source movement and one positive destination movement.
    These writes commit or roll back together.
-   Transfer events are excluded from income/expense activity and
    aggregates. Same-currency transfers store equal source and
    destination amounts; cross-currency transfers require a separate
    explicit-rate workflow and are not part of this manual flow.
-   Cross-currency transfer records source amount, destination amount,
    and applied rate.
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

## 6. Net worth

Net worth at time T:

`Net worth(T) = Σ assets valued at T in base currency − Σ liabilities valued at T in base currency`

Rules: - Define included accounts/assets/liabilities. - Convert each
amount using a selected rate valid for the valuation date. - Record rate
and valuation provenance used. - Do not use today's exchange rate to
silently rewrite historical net worth. - Exclude goals as separate
assets. - Avoid double-counting investment cash if it is already
included as an account.

## 7. Budget calculations

-   Expense splits contribute to category actuals.
-   Refunds reduce the relevant category actual only if policy says they
    reverse prior spending; linked refunds should reverse the original
    allocation where possible.
-   Transfers excluded.
-   Investment buys excluded.
-   Loan principal excluded from consumption spending; interest included
    as expense.
-   Budget period boundaries use the user's selected calendar/time zone,
    converted consistently to canonical dates.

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
