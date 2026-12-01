# 03 --- Feature Backlog

Priorities: - **P0:** Required for MVP. - **P1:** Strong candidate for
first follow-up release. - **P2:** Later release. - **Research:** Needs
technical, policy, legal, or product validation.

Effort is relative: S / M / L / XL. It is not a calendar estimate.

## Epic A --- Foundation and onboarding

  -------------------------------------------------------------------------------
  ID           Feature               Priority           Effort Acceptance notes
  ------------ ------------- ---------------- ---------------- ------------------
  A-01         First-run                   P0                S Persian and
               language                                        English
               selection                                       

  A-02         Base currency               P0                S Changeable later
               selection                                       with explicit
                                                               reporting behavior

  A-03         Calendar and                P0                M Jalali/Gregorian
               digit                                           display;
               preferences                                     Persian/Latin
                                                               digits

  A-04         Local-only                  P0                S No sign-up or
               onboarding                                      internet required

  A-05         Sample                      P1                M Clearly separated
               data/demo                                       from real records
               mode                                            

  A-06         App lock                    P1                M PIN/biometric; no
                                                               claim that it
                                                               encrypts database
                                                               by itself
  -------------------------------------------------------------------------------

## Epic B --- Accounts

  -----------------------------------------------------------------------------------
  ID           Feature                       Priority           Effort Acceptance
                                                                       notes
  ------------ --------------------- ---------------- ---------------- --------------
  B-01         Create/edit/archive                 P0                M Bank, cash,
               account                                                 savings,
                                                                       e-wallet

  B-02         Opening balance                     P0                S Currency and
                                                                       opening date
                                                                       required

  B-03         Account                             P0                M Filtered
               detail/history                                          transactions

  B-04         Derived account                     P0                L Rebuildable
               balance                                                 from opening
                                                                       balance and
                                                                       ledger

  B-05         Transfer between                    P0                M Atomic linked
               same-currency                                           movements
               accounts                                                

  B-06         Cross-currency                      P0                L Explicit rate
               transfer                                                and both
                                                                       amounts

  B-07         Account                             P1                M Compare app
               reconciliation                                          balance with
                                                                       user-entered
                                                                       statement
                                                                       balance

  B-08         Credit card/debt                    P1                L Correct
               accounts                                                liability
                                                                       semantics
  -----------------------------------------------------------------------------------

## Epic C --- Transactions

  -------------------------------------------------------------------------------
  ID           Feature                 Priority           Effort Acceptance notes
  ------------ --------------- ---------------- ---------------- ----------------
  C-01         Add/edit income               P0                M Positive amount;
                                                                 account and
                                                                 category

  C-02         Add/edit                      P0                M Positive amount;
               expense                                           account and
                                                                 category

  C-03         Transaction                   P0                M Date grouped,
               list                                              paginated

  C-04         Transaction                   P0                M Date, account,
               search/filter                                     category,
                                                                 amount, text

  C-05         Expense                       P0                L Sum must equal
               category splits                                   transaction
                                                                 total

  C-06         Refund                        P1                M Link to original
               transaction                                       expense
                                                                 optionally

  C-07         Notes and tags                P1                M Searchable

  C-08         Recurring                     P2                L User-confirmed
               transaction                                       or automatic
               rules                                             posting policy

  C-09         Transaction                   P1                M Quick repeat
               templates                                         with editable
                                                                 date/amount

  C-10         Bulk                          P2                M Must preserve
               edit/delete                                       audit/data
                                                                 integrity
  -------------------------------------------------------------------------------

## Epic D --- Categories and budgets

  ID     Feature                          Priority   Effort Acceptance notes
  ------ ------------------------------ ---------- -------- --------------------------
  D-01   Default localized categories           P0        M Seeded per language
  D-02   Custom categories                      P0        M Income/expense type
  D-03   Category archive                       P0        S Existing history remains
  D-04   Monthly overall budget                 P0        M Actual vs planned
  D-05   Category budgets                       P0        M Expense splits included
  D-06   Budget rollover                        P2        M Explicit policy
  D-07   Budget alerts                          P1        M Local notifications
  D-08   Weekly/annual budgets                  P2        M Custom period support

## Epic E --- Dashboard and reports

  ------------------------------------------------------------------------------
  ID           Feature                  Priority           Effort Acceptance
                                                                  notes
  ------------ ---------------- ---------------- ---------------- --------------
  E-01         Total liquid                   P0                M Clearly
               balance                                            identifies
                                                                  included
                                                                  accounts

  E-02         Monthly                        P0                M Excludes
               income/expense                                     transfers and
                                                                  investment
                                                                  buys

  E-03         Recent                         P0                S Opens detail
               transactions                                       

  E-04         Budget progress                P0                M Consistent
                                                                  with budget
                                                                  query

  E-05         Portfolio                      P0                M Manual values
               summary                                            

  E-06         Net-worth                      P0                L Assets less
               summary                                            liabilities,
                                                                  with disclosed
                                                                  scope

  E-07         Cash-flow chart                P1                M Period
                                                                  selection

  E-08         Net-worth                      P1                L Immutable
               history                                            dated
                                                                  snapshots

  E-09         Category                       P1                M Based on
               breakdown                                          expense
                                                                  allocations

  E-10         PDF/Excel                      P2                L Persian
               reports                                            font/layout
                                                                  validation
  ------------------------------------------------------------------------------

## Epic F --- Portfolio and assets

  --------------------------------------------------------------------------------------------
  ID           Feature                         Priority           Effort Acceptance notes
  ------------ ----------------------- ---------------- ---------------- ---------------------
  F-01         Asset classes and                     P0                M Gold, shares, funds,
               custom assets                                             crypto, FX, property,
                                                                         vehicle, other

  F-02         Manual holding creation               P0                M Quantity, unit, cost,
                                                                         currency

  F-03         Manual valuation update               P0                M Date and valuation
                                                                         source

  F-04         Portfolio total                       P0                M Convert using
                                                                         stored/selected rates

  F-05         Asset allocation chart                P1                M Group by class

  F-06         Buy/sell trade ledger                 P1               XL Fees,
                                                                         realized/unrealized
                                                                         P&L

  F-07         Dividend/distribution                 P2                M Cash flow and income
               tracking                                                  classification

  F-08         Gold unit helpers                     P1                M Gram, 18K, coin
                                                                         types, configurable
                                                                         units

  F-09         Market price provider                 P2                L No provider
               abstraction                                               hard-coded into
                                                                         domain

  F-10         Historical performance                P2               XL Time-weighted or
                                                                         money-weighted
                                                                         methodology defined
  --------------------------------------------------------------------------------------------

## Epic G --- Capture and import

  ------------------------------------------------------------------------------------
  ID           Feature                Priority           Effort Acceptance notes
  ------------ -------------- ---------------- ---------------- ----------------------
  G-01         Receipt image                P1                M Local file reference
               attachment                                       

  G-02         On-device OCR                P1                L Review before save

  G-03         Receipt field                P2                L Merchant/date/total,
               extraction                                       confidence

  G-04         Receipt                      P2               XL Locale and merchant
               line-item                                        templates
               parsing                                          

  G-05         CSV import                   P1                L Mapping, preview,
                                                                duplicate review

  G-06         PDF statement                P2               XL Format-specific
               import                                           

  G-07         Android SMS            Research                L No permission
               parser                                           implementation until
               framework                                        approved

  G-08         Android SMS            Research               XL Policy/legal/device
               capture                                          validation required

  G-09         Notification           Research                L Must not be used to
               capture                                          circumvent SMS policy
               alternative                                      

  G-10         Import review                P1                M User confirms before
               queue                                            posting

  G-11         Duplicate                    P1                M Explain match; do not
               detection                                        silently discard
  ------------------------------------------------------------------------------------

## Epic H --- Backup and privacy

  -------------------------------------------------------------------------------
  ID           Feature                  Priority           Effort Acceptance
                                                                  notes
  ------------ ---------------- ---------------- ---------------- ---------------
  H-01         Versioned local                P0                L Full database +
               backup                                             attachments
                                                                  manifest

  H-02         Restore                        P0                L Validate before
               validation                                         replacement

  H-03         Backup            P0 release gate                L Key derivation
               encryption                                         and recovery UX

  H-04         Export selected                P1                M User-selected
               CSV data                                           scope

  H-05         Data                           P1                M Explicit
               deletion/reset                                     confirmation

  H-06         Privacy                        P2                M Explain local
               dashboard                                          data and
                                                                  permissions

  H-07         Cloud backup                   P2               XL Optional and
                                                                  encrypted

  H-08         Multi-device                   P2               XL Conflict
               sync                                               resolution and
                                                                  identity model
  -------------------------------------------------------------------------------

## Epic I --- Intelligence

  -----------------------------------------------------------------------------------
  ID           Feature                      Priority           Effort Acceptance
                                                                      notes
  ------------ -------------------- ---------------- ---------------- ---------------
  I-01         Spending trend                     P2                M Deterministic
               insights                                               rules

  I-02         Unusual expense                    P2                L Explain why
               detection                                              flagged

  I-03         Month-end forecast                 P2                L Explain
                                                                      assumptions

  I-04         Local                              P2               XL Tool-based,
               natural-language                                       read-only first
               assistant                                              

  I-05         Inflation-adjusted                 P2                L Data source and
               wealth                                                 date coverage
                                                                      disclosed

  I-06         Financial health                   P2                L Transparent
               indicators                                             formula; no
                                                                      misleading
                                                                      score
  -----------------------------------------------------------------------------------

## Suggested sequencing

1.  Foundation, accounts, transactions, ledger rules.
2.  Categories, budgets, dashboard, reports.
3.  Manual assets, holdings, valuations, net worth.
4.  Backup, restore, release hardening.
5.  CSV import and receipt OCR.
6.  Platform-specific SMS feasibility and implementation.
7.  Advanced portfolio accounting and analytics.
8.  Intelligence and optional synchronization.
