# DEV BRIAN Founder Control Centre

## Trusted role assignment
There is no public administrator registration. Register your ordinary customer account through FESTIVA, verify its email, and obtain its UUID from Supabase Authentication → Users. In trusted Supabase SQL Editor, assign the founder role:

```sql
insert into public.user_roles(user_id, role)
values ('REPLACE_WITH_YOUR_AUTH_USER_UUID'::uuid, 'founder')
on conflict(user_id) do update set role = excluded.role;
```

Never execute that statement using the public client. No automatic email-based founder promotion exists. Email addresses and profile metadata cannot grant admin rights. Sign out and back in, then open `/#admin`. Every founder endpoint verifies the Supabase access token, checks the server-owned role record and checks account status. Hidden navigation is not the security boundary.

Remove access through trusted SQL: `delete from public.user_roles where user_id = 'THE_UUID';`. Protect the Supabase/Vercel operator accounts with MFA. App-level founder step-up MFA is not implemented in this release; enable it before delegating high-risk administration.

## First genuine product
1. Open Products → Add record. Enter real name/slug, description, category, whole-KSh price and license. Save as **draft**.
2. Open Details and copy its UUID.
3. Open Files. Upload your actual rights-cleared deliverable as `Digital product file`, with a file name and version.
4. Upload a PNG/JPEG/WebP preview, select “Use preview as cover image”. No SVG or active HTML previews are accepted.
5. Edit the product and set `status` to `published`. The API rejects publication if no active digital file exists.
6. Check the public catalogue, price, preview and product page. Complete a genuine sandbox purchase before production testing.

Uploads through the founder application have a **3 MB ceiling** to remain below the Vercel request-body limit after base64 encoding. Supported digital files: PDF, ZIP, PNG/JPEG/WebP, plain text and HTML/CSS/JS/JSON deliverables. Active code is stored privately and downloaded, never executed as a storefront preview. DOCX and other binary formats must be packaged in ZIP in this release.

For larger rights-cleared deliverables up to the bucket's 50 MB limit, use trusted Supabase Storage Dashboard → `digital-products`, scan the file, upload it, then insert its metadata through trusted SQL:

```sql
insert into public.product_files(product_id,path,file_name,mime_type,size_bytes,version)
values ('PRODUCT_UUID','TRUSTED_UPLOADED_PATH','product.zip','application/zip',ACTUAL_BYTES,'1.1');
```

Do not make the bucket public. Use a new path for each version. Preserve older versions unless access must be revoked. Customer library lists available file versions. Deactivating a product file stops it qualifying for publication/checkout; previous buyers can still retrieve older non-revoked files. Revoke compromised customer permissions through Downloads records; remove compromised files via a documented storage/operator process.

## Catalogue and content controls
- Categories: name, slug, parent UUID, sort position, visibility. Delete only when unreferenced; FK constraints reject unsafe deletion. Category-parent cycles are rejected by a database trigger.
- Products: draft/publish/archive, regular/sale price, tags, features, file format, license, optional finite stock, featured and trending.
- Bulk selected products: publish or archive. Operations are per-product audited writes, not one atomic batch; a failure may leave earlier selected products updated.
- Coupons: uppercase code, fixed/percentage amount, date window, minimum spend, product/category UUID arrays, total and per-customer use limits. Pending order quotes reserve uses; expired uninitiated quotes are cancelled. Initiated ambiguous payments keep their reservations until resolved.
- Reviews: only verified buyers can submit; founder approves genuine reviews.
- Customer status: suspend/reactivate; purchases, total spending, latest order and recent support history are database-backed.
- Expenses: add processing/operating/marketing/tax/other costs. Supporting uploads return a reference to save in `document_path`. Details opens a short-lived private document link.

Many low-frequency founder editors use a labelled JSON field editor. This is a working schema-driven admin interface, not a fully bespoke form for every table. Details exposes UUIDs for safe relationships. Invalid field keys are denied by the API; database constraints validate type/relationship rules. UUID-array eligible products/categories in coupons must include the actual specific category IDs intended.

## Site settings
All public storefront settings are content only. **Never put secrets in site_settings.** Keep them in server environment variables.
- `announcement`: public string; customer can dismiss it.
- `hero`: object with `eyebrow`, `title`, `description`.
- `homepage_sections`: ordered array of `departments`, `trending`, `bestsellers`, `new`, `christmas`, `personalized`, `creators`, `planners`, `developers`, `offers`, `reviews`, `newsletter`, `cta`. Omitted sections are hidden; supplied order is applied. Personalized/creator panels share one visual row, so that pair moves together.
- `support_email`: real public support address.
- `social_links`: map of platform names to HTTPS links.
- `licensing`: general public license description.

Homepage product groups come from real catalogue filters; there is no arbitrary drag-and-drop page builder or image-banner CMS.

## Money and support
Transactions are read-only. Query M-Pesa is a provider query, not a manual “mark paid” button. Resend receipt is allowed only for paid orders. Support tickets allow customer and founder replies. Full refunds must first be processed externally; record the actual refund reference/amount to revoke library access and preserve an audit trail. Partial refunds and automatic B2C refunds are not available.

Reports provide actual aggregate KPI/period comparisons, 12 accessible chart datasets, filtered CSV exports and browser-print reports. Table exports include the currently displayed page, not the entire customer database. Aggregate revenue is not profit. Tax/processing costs are manual expense records until a trusted accounting/payment-fee integration is added.
