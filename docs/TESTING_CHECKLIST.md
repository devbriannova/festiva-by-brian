# FESTIVA acceptance checklist

## Executed locally
- [x] JS syntax checks for frontend, backend, provider module and worker.
- [x] Fourteen unit/static/isolated-provider checks (`npm test`).
- [x] Ten migrations + seed applied to an isolated PostgreSQL-compatible PGlite database with test-only auth/storage scaffolding.
- [x] Fourteen database integration checks: profile trigger, server price/coupon/stock, checkout idempotency, coupon reservation, one-time STK claim, duplicate settlement, cross-user denial, download cap/log, unknown/failure safety, quote expiry, RLS denial, full refund/revocation, analytics and FK-safe deletion.
- [x] Thirty-six guest browser checks across 360, 390, 768, 1440 px: home/explore/cart/checkout/studio/account/admin/privacy, no document-level horizontal overflow, no JS runtime errors, failed-config login, search error state, original PNG export and offline fallback.
- [x] Desktop/mobile/studio visual review; corrected a clipped mobile hero and confirmed corrected previews.
- [x] Production dependency audit: zero known findings at packaging time.

Test fixtures are isolated from production seed and shipped product inventory. Tests that directly call settlement with a fixture response test database logic, **not** the authenticity of a real Safaricom transaction. PGlite is not Supabase Storage/Auth/PostgREST or a high-concurrency production environment.

## Customer journey — live tests still required
- [ ] Fresh HTTPS visit: first-visit intro, Skip, reduced motion, no returning-visitor delay.
- [ ] Actual published preview loads; catalog name/category/subcategory/price/discount/format/rating/sales-sort/pagination work.
- [ ] Public `/product/slug`, canonical, Open Graph and Product/Offer microdata are valid and indexable.
- [ ] Register actual account; email verification arrives; login/logout/session persistence work.
- [ ] Profile edit/image upload; recovery link; password update; global sign-out.
- [ ] Wishlist save/remove, cart persistence and duplicate digital-license behavior.
- [ ] Quote displays authoritative server price/coupon and customer accepts final amount.
- [ ] Correct phone receives sandbox STK; production phone receives approved low-value real STK only after release approval.
- [ ] Compare stored amount/reference with provider evidence; callback triggers independent STK Query.
- [ ] Paid order creates exactly one entitlement/financial sale/receipt job; duplicate callback cannot duplicate fulfilment.
- [ ] Receipt is delivered to a real inbox; My downloads lists real files/version/license/order reference.
- [ ] Signed URL expires; a new authorized link can be requested; historical version downloads work.
- [ ] Buyer review moderation; support ticket/reply; notifications and opt-in newsletter/unsubscribe.
- [ ] Studio save/reload uploaded image and original PNG export on actual Android/iOS devices.

## Founder journey — connected browser tests still required
- [ ] Assign role through trusted operator SQL; ordinary users cannot promote themselves.
- [ ] Founder login; add draft, file, preview, publish; edit/unpublish/archive; bulk actions.
- [ ] Categories reorder/hide/rename; unsafe deletion rejected.
- [ ] View customers, purchases, support history, orders and payment events.
- [ ] Query actual payment status; resend verified receipt; record externally completed full refund.
- [ ] Add expenses/supporting document; private evidence link and filtered page CSV.
- [ ] Actual KPIs with previous-period comparisons, 12 chart datasets, dates, CSV and print report.
- [ ] Homepage configuration/hide/reorder; actual campaign attribution and newsletter dispatch.
- [ ] Audit rows exist with correct actor for API changes; direct SQL audit may have a null actor and must be correlated with operator logs.

## Required failure/security tests
- [ ] Invalid/expired token and suspended profile are rejected by API.
- [ ] Customer B cannot read/download Customer A's purchases via API or direct anon/authenticated SQL client.
- [ ] Authenticated public key cannot execute service-only checkout/settlement/refund/download RPCs or write roles.
- [ ] Fake callback ResultCode 0 **with provider query failure** does not fulfil.
- [ ] Invalid/missing callback token rejected; unknown provider reference acknowledged without settlement.
- [ ] Cancelled, timed-out, failed, duplicate and delayed provider results do not create duplicate files/revenue.
- [ ] Provider initiation network ambiguity does not auto-retry or invent success; operator procedure is proven.
- [ ] Missing file, expired signed URL, revoked/full-refund entitlement, exhausted download limit.
- [ ] Wrong MIME/header, oversized upload and active SVG previews rejected.
- [ ] Invalid, expired, overused and ineligible coupon; concurrent limited-stock purchases and duplicate idempotency keys.
- [ ] Cross-origin browser write rejected; XSS strings render as literal text; private responses never cached.
- [ ] Database failure, provider failure, SMTP/Resend failure and cron failure surface safe user messages and operator alerts.
- [ ] Restored backup preserves purchase permissions and financial evidence; storage restore tested independently.
- [ ] Real phones, iPhones, tablets, Safari/Chrome/Firefox and PWA installed/offline/update behavior.
- [ ] Production performance/load and security assessment.

**Final acceptance cannot be signed until a real rights-cleared product is purchased with an approved real payment and delivered securely, and the founder management journey is verified on the deployed stack.**
