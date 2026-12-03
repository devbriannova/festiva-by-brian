# Implementation status — honest launch gates

“Implemented” means source supplied, not live-certified. No stage is declared fully complete without its relevant live tests.

| Stage | Delivered | Verification / outstanding |
|---|---|---|
| 1 Storefront | Original premium responsive editorial homepage, splash/skip/replay, SVG emblem, search, navigation, detail/catalog/cart views | Guest browser and visual checks passed; actual product imagery awaits founder uploads |
| 2 Database/security | Ten migrations, normalized schema, indexes, RLS, server-only RPCs, seed departments | Applied and transaction-tested in isolated PGlite; live Supabase/PostgREST/storage testing pending |
| 3 Accounts | Supabase Auth signup/verification/login/reset, profile/image, session persistence/global sign-out, retention-aware deletion | Source and guest failure states checked; actual Auth/SMTP/browser journey pending |
| 4 Catalogue/files | Six departments/36 subcategories, pagination/filter/sales/rating, founder product/file management and versions | Schema and ownership tested; actual cloud upload/download pending |
| 5 Checkout | Persistent one-license cart, authenticated quote, server pricing/coupons/stock/terms, explicit final-price confirmation | Database pricing/idempotency/reservation tests passed; connected browser journey pending |
| 6 M-Pesa | Daraja OAuth/STK/query/callback, safe states, one-time initiation claim, reconciliation queue | Isolated payload tests only; sandbox and real-money tests pending |
| 7 Fulfilment | Atomic paid entitlements/receipt jobs, private short-lived links, limits/logs/revocation | Database ownership/idempotency/refund tests passed; actual signed storage link/receipt tests pending |
| 8 Customer area | Overview/all-time purchase totals, orders/details/search, downloads/versions, wishlist/drafts/payment history/support/profile/security/notifications | Guest protection checked; authenticated browser tests pending |
| 9 Founder area | Protected 20-section control centre, CRUD/JSON editors, product bulk actions, customers/support/finance/audit | Server authorization design supplied; connected founder browser end-to-end pending |
| 10 Analytics/finance | Real KPIs/comparisons, 12 accessible hover/data/CSV charts, expenses, immutable verified sales, external full refunds, prints | Aggregation/refund tested in isolated DB; actual charts/fee records/operating reconciliation pending |
| 11 PWA/SEO | Icons/manifest, static offline fallback/update prompt, SSR public product pages/microdata/sitemap | Guest offline and PNG checks passed; hosted installability/SEO/real-device checks pending |
| 12 Deploy/QA | Vercel config/env template/GitHub guide/test checklist/audit results | Source packaged; no hosted deployment or complete real purchase has occurred |

## Explicit limitations
- No live Supabase, Safaricom, Resend or Vercel credentials were supplied. Commerce acceptance is not yet met.
- Founder low-frequency editors are functional schema-driven JSON forms, not custom polished forms for every entity.
- One digital license per product; quantity changes for physical/multi-unit stock are not included. KES whole-shilling payments only.
- PayBill Daraja STK flow only; Till/Buy Goods needs authorized provider-specific adaptation. No extra payment gateway enabled.
- Full external refund recording only; no automated B2C or partial refunds. Processing/tax/operating costs are entered manually.
- Studio exports PNG. PDF/animated invitation/video exports and paid made-to-order approval workflows are not included. Saved creations are owner-specific records; they are not a custom-services order workflow.
- App-level founder MFA, device-session inventory, malware quarantine, background web push, centralized alerting and pentesting remain hardening work. Browser notifications poll only while the app is visible/open and permission is granted.
- Offline fallback is honest static content, not an offline private library/catalogue. Payments never happen offline.
- Product SSR pages provide indexable metadata and a purchase-view link; the fully interactive storefront uses hash routing. Dynamic sitemap stops at 50,000 products.
- Homepage sections/hide/reorder and hero/announcement/social content are configurable; no arbitrary banner-image CMS or drag/drop page builder. The personalization/creator panels move as a shared row.
- Current page CSV exports only. Customer summaries are all-time; history/detail lists are paginated or capped. Campaign dispatch scans up to 10,000 confirmed subscribers in five-recipient batches. No open-tracking claims.
- Undefined provider statuses and ambiguous STK initiation stay unresolved, not paid. Manual provider-ID reconciliation must be operationally proven before commercial launch.
- Uploaded content rights, legal business identity, consumer terms, retention/tax obligations and production secrets are founder responsibilities and launch gates.

This package is a substantive marketplace implementation, **not a claim that every requirement is launch-certified**. Use the testing checklist to close the remaining gates before accepting customer money.
