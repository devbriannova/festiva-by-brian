# Security and reliability

## Boundaries
- Browser receives only the Supabase URL/anon key and readiness flags. Passwords are managed by Supabase Auth.
- Browser tokens are validated with Supabase `getUser`, not merely decoded.
- Private operations check user ownership; founder operations additionally query server-controlled roles.
- Sensitive tables are RLS-enabled. Anonymous users can read only published public catalogue/content. Browser clients cannot mutate orders, payments, entitlements, files, roles or audit records.
- Security-definer transaction RPCs are executable only by `service_role`; they set a fixed search path.
- Bearer-token API uses same-origin validation on browser writes. Tokens are not sent in cookies, so traditional cookie CSRF does not authorize requests. External callbacks/cron have independent secret checks.
- Persistent database rate limiting is shared across function instances; it fails closed if unavailable. Prefer additional Vercel/WAF/Auth rate controls in production. IPs are hashed before rate-limit storage; unneeded counters are purged.
- Content is escaped in UI, SSR and email. No user-supplied HTML is rendered. Public app uses local JS and a CSP that excludes inline executable scripts, framing and foreign active content. Studio images are non-SVG raster files.

## Payment invariants
Final amounts are computed transactionally from database product prices, not the client cart. Quotes reserve finite stock and coupons. STK initiation is claimed once under database locks. Requests are reference-bound to stored amount/customer phone.

A token-protected callback is not a cryptographic proof of Safaricom origin. It is stored as `untrusted-callback` with minimal fields and triggers an authenticated **Daraja STK Query** for the known transaction. Only the trusted query can call server settlement. Successful settlement, permissions, financial record, notification and receipt job are atomic. Duplicate settlement is idempotent. Failure cannot create access. Unknown statuses retain pending state and require reconciliation.

Safaricom's query confirms the stored STK request; callback receipt metadata is not promoted into authoritative financial records. Provider settlement statements and processing fees require external accounting reconciliation. Real merchant settlement must be compared against FESTIVA records before launch and regularly thereafter.

Locks use order → payment ordering for settlement/claims/expiry. Coupon/product reservation prevents over-limit use in normal checkout. Late successes after a definitive failure can require stock/coupon operational review. This version does not implement a distributed external payment transaction; unknown initiation without a provider ID is a manual exception, not falsely paid.

## Downloads and uploads
Private buckets, ownership verification, paid-order check, revocation and per-permission limits gate each signed link. File URLs expire in 60 seconds. Storage providers' signed URLs necessarily encode an object reference; no unrestricted URL or separate storage-path listing is exposed to customers. Anyone possessing a still-valid signed URL may use it until expiry. Revocation blocks new links; it cannot recall a previously generated link before its TTL ends. Download history means **authorized link generation**, not a verified complete file transfer.

Raster headers, allowlisted types and a strict 3 MB API size limit are checked. SVG/HTML previews are rejected. ZIP/code deliverables are allowed only as private downloads. File signature checks are not malware scanning. Add an antivirus/quarantine workflow and image re-encoding/metadata stripping before accepting files from untrusted creators. This founder-only upload release assumes trusted, rights-cleared product uploads. Do not promise hostile-upload safety.

## Authentication and data
Session persistence uses the Supabase browser SDK. XSS remains a critical token risk; preserve escaping/CSP and avoid untrusted scripts. Global sign-out invalidates refresh sessions, not already issued JWTs until expiry. App-level MFA, device-session inventory, CAPTCHA, step-up authorization and centralized security monitoring remain launch-hardening work. Supabase/Vercel operator MFA should be enabled immediately.

Account deletion rejects retained purchase/support records; support must follow a reviewed anonymization/retention workflow. Production contact details and lawful retention periods must be set before launch. Exported CSV cells beginning with spreadsheet formula characters are prefixed to reduce formula injection. Authorized exports still contain personal data; protect them.

## Offline, SEO and privacy
The worker caches only an allowlist of static CSS/icons/offline content. Authentication, API requests, product SSR pages and private downloads are never cached. Offline mode never reports a successful order or payment. It does not provide a complete offline product catalogue.

Public `/product/slug` endpoints return indexable SSR product information with semantic Product/Offer microdata, canonical and social metadata. The richer interactive purchase view uses hash routing. Account/admin/checkout are hash routes with client noindex; no private data is present in the public HTML shell. Robots exclusion is supplementary, never authorization. Dynamic sitemap supports up to 50,000 products; split it before exceeding that.

## Operations and recovery
1. Enable Supabase managed backups/PITR according to plan. Back up **storage separately**; database backups do not contain uploaded binary objects.
2. Keep encrypted private backups of product files and finance evidence with restricted operator access.
3. Define desired RPO/RTO, alerting and restore procedures; practice restoring database and storage into an isolated project.
4. Record migration version, restore metadata and reconcile orders/payments after any recovery. Never blindly replay paid callbacks from untrusted payloads.
5. Rotate exposed service-role/Daraja/Resend/callback/cron credentials and redeploy. Old callback secrets may cause provider retries; plan controlled transitions.
6. Monitor unknown/failed payments, stuck receipt jobs, cron throughput, download abuse and unauthorized founder attempts. Current API logs are minimal to avoid leaking secrets. Central alerting is not included.
7. Audit production/runtime and dev-tool dependencies before every release. Included runtime dependency audit found zero known advisories at package time; this is not a penetration test and advisories change.
8. Rate/load/penetration testing, live platform testing and legal review are release gates, not claims made by this package.
