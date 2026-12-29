# Alkamly — Yemen Product Baseline

## Identity
- Product/store name: **تموينات الكاملي**
- App identity: **Alkamly**
- Language: Arabic first, right-to-left; English may be offered as a secondary language.
- Currency: Yemeni rial (YER), displayed as ر.ي.
- Brand palette: deep green, warm amber, off-white surfaces.

## Scope
The first release is a focused customer debt ledger for the grocery store:
- Customer records and contact details.
- Customer-by-customer ledger.
- Credit and payment/debit entries.
- Running balance and clear receivable/payable summaries.
- Transaction history and date filters.
- Local export and backup/restore.

Out of scope for the first release:
- Full POS checkout.
- Inventory and barcode management.
- Indian GST/UPI workflows.
- Mandatory cloud login or online dependency.

## Data and reliability
- SQLite is the local source of truth.
- The app must remain usable offline.
- Amounts are stored as numeric values and formatted as YER at the presentation layer.
- Ledger changes must be atomic and balance calculations must be covered by tests.
- Backups must be versioned, validated before restore, and never overwrite the live database until validation succeeds.
- Google Drive backup is optional and must not block normal local use.
- Keep repository/data-source boundaries so cloud backup can be added without coupling UI to Drive APIs.

## Migration and compatibility
- Keep the existing database filename during rebranding.
- Do not drop or rewrite existing user data as part of visual branding.
- Review INR/GST-specific business logic before using it for Yemen.
- Preserve the existing upstream branch; work on `feat/alkamly-yemen-brand` until a reviewed merge is approved.

## Acceptance gates
1. Arabic RTL launch and Alkamly branding.
2. YER formatting and correct ledger arithmetic.
3. Customer and transaction CRUD with offline persistence.
4. Backup/restore integrity and recovery tests.
5. Android release build and on-device smoke test.
