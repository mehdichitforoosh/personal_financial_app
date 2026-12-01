# 07 --- Platform and Integration Constraints

## 1. Platform strategy

Android and iOS are both first-class products, but not every
operating-system capability is shared.

The product must not expose a feature on a platform where the OS does
not provide the required access.

## 2. SMS capture

### Android

Bank SMS parsing is desirable for the Iran market, but it is a
release-risk item, not an assumed MVP capability.

Google Play restricts SMS and Call Log permissions. Its policy
identifies SMS-based money management (for example, budgeting) as a
potentially eligible use case, but eligibility is subject to policy
conditions and review. Some general permission guidance requires apps
requesting SMS permissions to be the default SMS or Assistant handler,
with limited policy exceptions. The app must not assume approval.

Before implementation: 1. Define the exact core user-facing SMS
money-management feature. 2. Review the current Play Console policy and
declaration requirements. 3. Confirm whether the proposed app and
distribution channel qualify. 4. Document prominent disclosure and
consent. 5. Minimize data accessed and retained. 6. Obtain policy/legal
review for the intended distribution markets. 7. Keep the app fully
functional without SMS access.

Do not: - Add SMS permissions speculatively to the manifest. - Use
notification access as a workaround to circumvent SMS policy. - Upload
SMS contents to a server. - Parse unrelated personal messages. - Store
entire SMS inbox history unnecessarily. - Make the app unusable if
permission is denied.

If approval is not viable, use: - Manual transaction entry. -
User-selected statement import. - Receipt scanning. - Explicit user
share/import workflows where available.

### Android implementation boundary

If approved, implement a native Android adapter behind a Dart interface.
Keep: - Sender/bank identification. - Bank-specific parser registry. -
Normalized transaction candidate model. - Duplicate detection. - User
review and confirmation.

Parser examples must be tested using synthetic fixtures. Bank-specific
SMS formats change and should be versioned.

### iOS

Do not promise general SMS inbox reading. iOS does not provide
third-party apps with unrestricted access to the user's SMS inbox.

On iOS, prioritize: - Manual entry. - Receipt OCR. - CSV statement
import. - User-initiated file import.

The shared import domain model should be platform-independent.

## 3. Receipt OCR

Prefer on-device OCR to preserve offline operation and privacy.

Google ML Kit provides on-device APIs for Android and iOS and supports
offline processing for supported APIs. Validate supported scripts and
quality for Persian, Arabic numerals, Latin digits, mixed-language
merchant names, and Iranian receipt layouts before selecting it as the
production OCR engine.

OCR pipeline: 1. User captures/selects receipt. 2. Image is stored
locally. 3. OCR extracts text locally. 4. Locale-aware parser identifies
candidate fields. 5. User reviews and edits candidate. 6. User confirms.
7. Transaction is posted through normal transaction use case. 8. Receipt
remains attached if user chooses.

OCR limitations: - Thermal receipts may be faded. - Persian and Arabic
glyph variants may be mixed. - Merchant layouts vary. - Total and
subtotal can be confused. - Handwritten receipts may be unsupported. -
OCR confidence is not equivalent to financial correctness.

Never automatically post a receipt transaction in MVP.

## 4. Statement import

CSV is the recommended first statement-import format.

Requirements: - User chooses file. - User maps columns. - User chooses
date and amount formats. - User maps account and currency. - App shows a
preview. - Duplicate candidates are highlighted. - User confirms import.

PDF import is later because statement layouts vary by bank and may be
image-based.

## 5. Market prices and exchange rates

MVP uses manual valuation and manually entered exchange rates.

Future provider integrations must: - Be behind interfaces. - Disclose
source and timestamp. - Preserve historical rate snapshots. - Handle
stale/missing rates. - Never silently replace user-entered valuation. -
Support user override. - Work gracefully offline using last known
values, clearly marked stale.

Iran-specific market data may have licensing, availability, reliability,
and source-quality constraints. Do not hard-code one provider into the
domain layer.

## 6. Local storage and backup

-   Database and attachments live in app-controlled storage.
-   Use platform file pickers for user-selected import/export.
-   Do not request broad file-system access if scoped pickers are
    sufficient.
-   Backup format must be versioned.
-   Validate archives before restore.
-   Prefer encrypted backup with a user-controlled passphrase/key.
-   Explain that losing the passphrase may make backup recovery
    impossible.
-   Do not put secrets in plain preferences or SQLite.
-   The current `.pfa` backup encrypts the exported database snapshot;
    this does not encrypt the live SQLite database.
-   The current backup version omits receipt images and other
    attachments, and only restores archives matching the current schema
    version. Do not describe attachment backup, cloud backup, or
    cross-version migration as supported.

## 7. Privacy disclosures

Before enabling any sensitive integration, explain: - What data is
accessed. - Why it is accessed. - Whether processing is local. - What is
stored. - How to disable it. - How to delete imported records. - Whether
any data leaves the device.

No integration should be enabled by default if it requires sensitive
access.

## 8. Source references

These sources should be rechecked immediately before release because
platform policies and SDK behavior can change.

-   Google Play --- Use of SMS or Call Log permission groups:\
    https://support.google.com/googleplay/android-developer/answer/10208820
-   Android Developers --- Permissions used only in default handlers:\
    https://developer.android.com/guide/topics/permissions/default-handlers
-   Google ML Kit --- Developer guides and on-device capabilities:\
    https://developers.google.com/ml-kit/guides

This document is engineering guidance, not legal advice or a guarantee
of store approval.
