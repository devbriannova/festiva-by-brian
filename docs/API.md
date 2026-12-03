# API and architecture

Static frontend → same-origin Vercel API → Supabase/PostgreSQL/private Storage; API → Daraja and Resend. Supabase browser SDK handles Auth directly with the public anon key. The service-role key is held only by API.

## Public
- `GET /api/config`: non-secret URL/public key/readiness/environment.
- `GET /api/settings`: public content/categories/approved reviews/active campaign descriptors.
- `GET /api/catalog`: q/category/department/min/max/format/discount/trending/featured/rating/sort/page.
- `GET /api/product?slug=...`: published preview/product/reviews.
- `POST /api/subscribe`: confirmation email; confirm/unsubscribe are tokenized GET links.
- `POST /api/event`: limited allowed browsing events, random session ID.
- `POST /api/callback?token=...`: callback signal; provider query required.
- `GET /api/reconcile`: private cron bearer secret; bounded query/receipt processing.
- `/product/slug`, `/sitemap.xml`: public SSR product metadata and sitemap.

## Customer (Bearer access token)
- `GET /api/me`; `PATCH /api/profile`; `POST /api/delete-account`.
- `POST /api/quote`: products UUID array, Kenyan phone, coupon, terms true, UUID request_key, optional campaign ID. Creates pending stored quote; DOES NOT initiate payment.
- `POST /api/checkout`: stored order_id. Claims and sends STK once. Response remains pending.
- `GET /api/order-status?id=UUID`: owner-specific trusted query; rate-limited polling.
- `GET /api/account?section=...&page=...`: safe account records; latest 20 per page.
- `POST /api/download`: download_id/file_id; owner check/atomic log/signed link.
- `POST|DELETE /api/wishlist`; `POST|DELETE /api/creation`; customer raster upload/image URL.
- `POST /api/review`: verified purchase required and moderation reset.
- `POST /api/support`: create ticket or reply to owned ticket.
- `PATCH /api/notification-read`.

## Founder (Bearer access token + server role)
- `GET /api/admin/resources?table=...&page=...&search=...&status=...`: allowlisted records.
- `POST|PATCH|DELETE /api/admin/resources`: allowlisted fields/actions only. Verified commerce records read-only.
- `GET /api/admin/analytics?start=ISO&end=ISO`: aggregate KPIs/comparisons and charts; maximum 400-day range.
- `/api/admin/upload`, `/api/admin/document`, `/api/admin/customer`, `/api/admin/reply`.
- `/api/admin/reconcile`: trusted provider query, not manual settlement.
- `/api/admin/receipt`: paid-only resend queue.
- `/api/admin/refund`: record externally completed full refund; transactional revoke/audit.
- `/api/admin/campaign`, `/api/admin/campaign-send`: actual attributable order data and opt-in email dispatch.

## State machine
Quote → pending order + initiating payment → atomic initiation claim (`unknown`) → accepted STK (`pending` with stored provider ID) → independent provider query → `paid`/`failed`/still unresolved. Unknown initiation without an ID is an operator exception. Expired **uninitiated** quotes cancel and release reservations; initiated ambiguous quotes do not auto-release. Full external refund → order refunded + access revoked. Audit/history remains.

## Metrics definitions
Gross collected revenue sums final charged amounts for paid/refunded orders. Gross sales is pre-discount subtotal. Net sales excludes full refunds. Average order value is paid-order final total average. Contribution margin is estimated net sales less posted expenses, not audited profit. Conversion is paid orders / tracked visit sessions; tracking blockers and repeated orders affect it. Sales rankings use actual order lines. Download totals count authorized links. Date-selected order metrics use order creation time; refund chart uses financial refund date. Product/current published count comparisons are not a historical status snapshot. Accurate historical inventory/conversion/accounting reports need dedicated event/time snapshot semantics.

Date bucketing is currently UTC/database time rather than a selectable accounting timezone. Review EAT fiscal reporting requirements before using the reports for tax or audited accounting.
