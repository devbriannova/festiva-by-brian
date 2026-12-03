# FESTIVA — by DEV BRIAN
**Make Every Moment Worth Celebrating.**

A production-oriented, vanilla-JavaScript digital marketplace for Kenya: premium storefront, Supabase accounts and persistent commerce records, server-priced checkout, Daraja STK Push, verified fulfilment, private downloads, original personalization studio, founder management, finance, analytics and installable PWA.

## Read this first
This is a deployable **source implementation**, not a certified live commerce service. No private credentials, published products, fake customers, invented reviews, or successful payments are shipped. Missing configuration displays a helpful connection notice rather than a blank screen. The actual storefront screenshots show this unconnected state, not a live inventory. Studio screenshot contains intentionally entered preview text.

**Locally verified:** 14 unit/static/HTTP-fixture checks, 14 isolated PostgreSQL-compatible integration checks, and 36 guest-browser checks at four viewport widths. Production dependency audit reports zero known advisories at packaging time. These are not live Supabase, Safaricom, inbox-delivery or Vercel tests. Authenticated founder/customer browser journeys await connected services.

### Start here
1. `docs/DEPLOYMENT.md` — GitHub, Vercel, Supabase, Daraja and email.
2. `docs/ADMIN_SETUP.md` — trusted founder assignment and first real product.
3. `docs/SECURITY.md` — trust boundaries, upload/retention controls, backups.
4. `docs/TESTING_CHECKLIST.md` — full live acceptance journey and failure tests.
5. `docs/STATUS.md` — delivered capabilities and limitations, by stage.
6. `docs/API.md` — API actions and payment state machine.

## Local development
Use **Node 22**, not Node 16. Copy `.env.example` to `.env.local`, configure your own services, then run:

```sh
npm ci
npm run dev
```

The Vercel development server runs the static site and secure API together. Open the localhost address it prints. Opening `index.html` through `file://` does not run serverless APIs.

```sh
npm run check
npm test
npm run test:db
```

The database test uses an isolated PGlite database and artificial `auth`/`storage` scaffolding only inside tests. It does not contact or seed production. Supabase storage and Auth integration need live acceptance tests.

## Package structure
- `public/index.html` — primary storefront document, original editorial homepage and reusable templates.
- `public/style.css` — shared CSS variables, responsive storefront/dashboard/studio styling.
- `public/app.js` — modular-internal ES6 application; routing, catalog, accounts, studio and founder tools.
- `public/vendor/supabase.js` — pinned browser client, served locally to avoid a runtime CDN dependency.
- `api/index.js`, `server/` — secure Vercel operations, Daraja and email integration.
- `supabase/migrations/001…010` — normalized schema, RLS, atomic operations, analytics and delivery queues.
- `supabase/seed.sql` — six departments, 36 subcategories and public content configuration; no fake sales/products.
- `public/manifest.json`, `public/sw.js`, icons and offline page — installable PWA shell.
- `vercel.json`, `.env.example`, lockfile, tests and deployment documentation.

This version supports KES digital goods with one license per cart product and whole-shilling Daraja amounts. Refunds are recorded after completion through an authorized external provider workflow; this app does not initiate B2C refunds. A single-operator creative marketplace is included, not a multi-vendor payout platform.

**Commercial launch remains gated on credentials, legal/operator review, a real product upload and the live purchase-to-download acceptance test.**
