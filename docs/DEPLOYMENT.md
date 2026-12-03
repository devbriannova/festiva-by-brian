# Deploy FESTIVA

## 1. Service accounts and runtime
Create your GitHub repository, Vercel project, Supabase project, Safaricom Daraja app and Resend account. Use Node 22. Keep sandbox and production projects separate. Production configuration targets a Vercel plan with frequent cron jobs and a 300-second function duration (typically Pro with appropriate runtime settings). Check your plan's current limits. If using Hobby, change the cron to `0 6 * * *`, reduce `maxDuration` to a supported value and expect slower unattended reconciliation; this is not recommended for an active commercial store.

## 2. Database
In a fresh Supabase project, run these files in SQL Editor in order:

1. `001_schema.sql`
2. `002_security.sql`
3. `003_transactions.sql`
4. `004_analytics.sql`
5. `005_catalog_and_expiry.sql`
6. `006_claims.sql`
7. `007_customer_summary.sql`
8. `008_campaign_delivery.sql`
9. `009_reconciliation_queue.sql`
10. `010_category_integrity.sql`
11. `supabase/seed.sql`

Migrations are one-time, transactional migrations; do not repeatedly run the first file on an existing production schema. Record migration history and back up before updates. The seed is conflict-safe. Storage buckets are created by migration 002. RLS denies all browser commerce writes. API uses a service-role key only after validating authentication and authorization.

## 3. Authentication
Enable email/password authentication and **email confirmation**. Set password minimum to at least 12 characters and enable available leaked-password protections. Set a short JWT lifetime appropriate to your risk policy. Configure production SMTP in Supabase for verification and password reset; the default shared sender has restrictive limits and is not a production email setup.

In Supabase Authentication → URL Configuration:
- Site URL: your final HTTPS Vercel/custom domain.
- Allowed redirect URLs: that domain's `/**`, plus your local Vercel-dev address during development.
- Do not add broad untrusted redirect domains.

The app uses the same HTTPS origin for account confirmation and recovery. Check an actual confirmation link and a password recovery link on desktop and mobile. Auth verification/reset emails use Supabase SMTP; order receipts and newsletters use Resend.

## 4. GitHub and Vercel
Upload the contents of this project to GitHub, including hidden `.env.example` and `.gitignore`, excluding `node_modules`, `.env.local` and actual secrets. Import the repository into Vercel:
- Framework preset: Other.
- Project root: project repository root, not `public`.
- Output directory: `public` (also declared in configuration).
- No frontend bundling is required; static JS is already browser-ready.
- Node runtime: 22.x.
- Backend functions: `api/index.js`.

In Vercel Settings → Environment Variables, enter values from `.env.example` for Production and the appropriate isolated Preview environment. **Local `.env.local` variables do not transfer to Vercel. Redeploy after any change.** `APP_URL` must be the exact canonical origin, such as `https://festiva.example`, without a trailing slash. Browser write operations from another origin are intentionally rejected.

`SUPABASE_URL`: project URL. `SUPABASE_ANON_KEY`: public anon key. `SUPABASE_SERVICE_ROLE_KEY`: private legacy service-role key, never the anon key. Confirm the public configuration response contains only the URL, public key and readiness flags.

Generate long independent random values for `MPESA_CALLBACK_SECRET` and `CRON_SECRET` using a password manager or `openssl rand -hex 32`. Never publish them or paste them into screenshots.

## 5. M-Pesa sandbox, then production
Daraja app requires consumer key/secret, business short code and online-payment passkey. Set:
- `MPESA_ENV=sandbox` during sandbox tests; `production` only after approval.
- `MPESA_CONSUMER_KEY`, `MPESA_CONSUMER_SECRET`, `MPESA_SHORTCODE`, `MPESA_PASSKEY`.
- `MPESA_CALLBACK_SECRET`, `APP_URL`.

The included request uses `CustomerPayBillOnline` (PayBill). If your authorized merchant setup is Buy Goods/Till, obtain the appropriate transaction type and PartyB configuration from Safaricom and adapt/test it before launch. Do not assume PayBill defaults fit every business.

The public callback URL is constructed on the server from your HTTPS origin and secret callback token. Configure Daraja's authorized domains/settings as required. Provider credentials and passkey are used only server-side. Timestamps use East Africa Time. Amounts are whole KES.

Checkout first creates a **pending server-priced order quote** and displays the real discounted amount. Customer explicitly sends the STK request for that stored order. Callback data is an untrusted signal: the app calls Daraja STK Query for the stored CheckoutRequestID before settlement. Query ResultCode 0 is the trusted success boundary. Unknown statuses stay pending and do not unlock files.

Callbacks may be missed. Customer order polling, founder Query M-Pesa and scheduled reconciliation check provider status again. Cron uses the private `CRON_SECRET` Authorization value. The queue checks five identified payments per run and backs off for five minutes; tune throughput after load tests.

If the initiation request times out after Safaricom accepts it, an order can remain **unknown without a checkout ID**. This is intentionally not retried automatically. Investigate merchant records/server logs with the order reference, locate the authoritative provider identifier and use a trusted operational reconciliation process. Never manually click an invented success flag or change an order to paid. Resolve this exception handling with your Daraja operations team before launch.

## 6. Email
Verify your sender domain in Resend (SPF/DKIM and relevant DNS). Set `RESEND_API_KEY`, `EMAIL_FROM`, and real support details. Receipts are queued transactionally with paid fulfilment. Polling/cron processes up to two receipt jobs per invocation; Resend idempotency keys reduce duplicate provider submissions. “Sent” means accepted by the email provider, not guaranteed inbox delivery. Test real inbox and spam-folder delivery.

Newsletter confirmation is double opt-in. In Marketing, add campaign name/description, open Details and send batches of five confirmed subscribers. Campaign links use `?ref=slug`; orders persist campaign attribution. Campaign results include attributed sales and provider-accepted sends, not invented opens/click rates. This first version supports up to 10,000 subscribers in dispatch scans; larger lists need a paginated queue. Links include an unsubscribe action.

## 7. Finish business configuration
Create your founder account and assign its role using `ADMIN_SETUP.md`. Publish your legal operator identity, real contact information, data-retention periods and professionally reviewed terms/privacy/refund/licensing policies. The supplied policy copy is a starter, not legal advice. Configure homepage sections/banners, real social links and support email. Add your actual domain to `public/robots.txt` as the Sitemap line. The dynamic sitemap and server-rendered `/product/slug` pages use `APP_URL`.

## 8. Launch gate
Run every live customer/admin/failure test in `TESTING_CHECKLIST.md`. Run a small authorized real-money purchase after sandbox testing and production approval. Verify the merchant payment, database status, receipt and authenticated file download. Back up the database and private buckets. Only then open the commercial launch.
