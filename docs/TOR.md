# Terms of Reference: Digital Crafter

| Item    | Value                                  |
| ------- | -------------------------------------- |
| Status  | Approved                               |
| Version | 1.2                                    |
| Date    | 2026-12-14                             |
| Scope   | Web application (mobile out of scope)  |

## 1. Background

Small custom-print and crafting businesses take orders for mugs, tarpaulins, shirts and similar items through chat apps, walk-ins and phone calls. Design files, sizes, prices and payment screenshots end up scattered across conversations. Orders get lost, specs get misread, and payments are hard to match to orders.

## 2. Objective

Build a web system for **one shop** where a client can request a customized product (for example, a mug with their own design, or a tarpaulin of a given size and layout), and the business owner can quote, confirm, produce and hand over that order in one place, with payment tracked through uploaded proof of payment.

## 3. Goals

1. Give clients one place to describe what they want: product, design file, size, quantity and notes.
2. Give the business owner a clear queue of requests, quotes, payments and production status.
3. Keep a full history per order: specs, design revisions, messages, quotes and payments.
4. Record payments through proof of payment, verified by the business owner. No payment gateway.

## 4. Users and roles

| Role                     | Description                                                                                             |
| ------------------------ | ------------------------------------------------------------------------------------------------------- |
| Client                   | Registers, submits custom order requests, approves quotes and design proofs, uploads proof of payment.  |
| Business Owner (Admin)   | Manages the catalog, reviews requests, sends quotes, verifies payments, updates production status.      |
| Staff                    | Helps the owner process orders, with permissions set by the owner (section A2).                         |

The existing RBAC module in the template will be reused for these roles.

## 5. Scope

### 5.1 In scope (v1)

#### A. Accounts

- An account is required to place an order. There are no guest orders.
- Client registration, login, email verification and password reset. Email must be verified before the first order.
- Client profile: name, mobile number (PH format, `+63`), address(es), and SMS opt-in (for when SMS is turned on).
- Owner account created by seed.

#### A2. Staff accounts and permissions

- Owner creates staff accounts (invite by email) and can deactivate them.
- Each staff account gets a set of permissions, chosen by the owner:

| Permission             | Default for staff |
| ---------------------- | ----------------- |
| View and manage orders, messages, mock-ups, status | On  |
| Create and send quotes                             | On  |
| Verify or reject payments                          | Off |
| Process cancellations and refunds                  | Off |
| Manage products and prices                         | Off |
| Manage shop settings, delivery zones, payment methods | Off |
| Manage staff                                       | Owner only |
| View sales reports                                 | Off |

- Built on the template's existing RBAC module.

#### B. Product catalog

- Owner manages product types (mug, tarpaulin, shirt, sticker, etc.).
- Each product has: name, description, photos, pricing mode, down payment percentage, and configurable options.
- Options examples:
  - Mug: type (white, magic, colored inner), size (11 oz, 15 oz).
  - Tarpaulin: width × height (ft), finish, eyelets.
  - Shirt: size, color, print area.
- Products can be marked active or inactive.

**Pricing mode** (set per product):

| Mode        | Use for                              | How the price is set                                                                                       |
| ----------- | ------------------------------------ | ---------------------------------------------------------------------------------------------------------- |
| Fixed price | Small, standard items (mugs, pins)   | Base price plus option adjustments (for example +₱30 for magic mug). Client sees the total right away.     |
| Per unit    | Size-based items (tarpaulin)         | Rate × measured unit (for example ₱X per sq ft). Client sees an estimate right away.                        |
| On quote    | Complex or one-off jobs              | Owner reviews the request and sends a quote.                                                               |

Rules:

- An order with only fixed-price or per-unit items gets an **automatic quote**. The owner still reviews the design and confirms the order (or adjusts the price, for example for a complex layout) before the client pays.
- An order with any on-quote item needs a manual quote for the whole order.

**Down payment percentage** (three levels, most specific wins):

1. **Shop default** in settings, for example 50%.
2. **Per-product override**, for example 100% for small mugs, 50% for tarpaulins.
3. **Per-quote override**: the owner may change the required down payment on a specific quote.

For an order with several items, the required down payment is the sum of each line total × that product's percentage. Delivery and extra fees use the shop default percentage. Setting 100% means full payment upfront; 0% means pay on pickup or delivery.

#### C. Custom order request (client)

- Choose a product and its options.
- Upload one or more design files (image or PDF) and reference images.
- Enter quantity, needed-by date, and notes or instructions.
- Choose fulfillment: pickup or delivery (with address and delivery area).
- See the estimated total when every item has a fixed or per-unit price, including the delivery fee.
- Submit the request and receive a reference number.

#### C2. Fulfillment and delivery fee (owner settings)

- Pickup: owner sets shop address, pickup hours and instructions.
- Delivery: owner manages a **delivery zone table**, each zone with a name (for example a city or barangay) and a flat fee.
- Owner can turn delivery on or off.
- For an address outside every zone, the delivery fee is set by the owner in the quote.
- Owner can override the delivery fee on any quote.

#### D. Quotation (owner)

- Review the request and its design files.
- Send a quote: item price, quantity, extra charges (layout fee, rush fee, delivery fee), discount and total.
- The required down payment is pre-filled from the product percentages (section B); the owner may change it.
- Set a quote validity date.
- Client accepts or rejects the quote, or asks for changes.

#### E. Design proof / mock-up approval

- Owner uploads a mock-up or layout proof.
- Client approves it or requests a revision with comments.
- Every revision is kept in the order history.
- The mock-up is made after the down payment. The owner may attach an optional watermarked preview to the quote.
- Free revisions per order (shop default 3, per-product override); further revisions add a configurable revision fee to the order (see [ORDER-FLOW.md](./ORDER-FLOW.md) section 5a).

#### F. Payment by proof of payment

- Owner configures payment methods shown to clients (for example GCash number, bank account, cash on pickup).
- Client uploads proof of payment: screenshot or photo, amount, method, reference number and date paid.
- Owner verifies or rejects the proof, with a reason when rejecting.
- The order tracks amount due, amount paid and balance.
- Supports down payment plus balance payment on the same order.
- Because the shop is BIR-registered and issues official receipts outside the system, the owner can record the **BIR official receipt number** against each verified payment, so every payment can be traced to its official receipt.

#### F2. Cancellation and refunds

| When                                                  | Who can cancel        | Refund                                                                      |
| ----------------------------------------------------- | --------------------- | --------------------------------------------------------------------------- |
| Before any payment is verified                        | Client or owner/staff | Nothing to refund.                                                          |
| After payment verified, before **In Production**      | Client requests; owner approves | Refund paid amount minus a cancellation fee (configurable %, default 0%; owner can adjust per case). |
| During or after **In Production**                     | Owner only            | No refund by default; owner may grant a partial refund (materials already used). |
| Cancelled by the shop (cannot fulfill)                | Owner                 | Full refund.                                                                |

- Refunds are sent outside the system (GCash, bank, cash). The owner records the refund amount, method, reference number and uploads proof of refund. The client is notified and sees it on the order.
- A client cancellation request requires a reason.
- Quotes not accepted by their validity date expire automatically; unpaid orders past a configurable number of days (default 7) are auto-cancelled, with an email reminder before that.

#### G. Order status tracking

Proposed order flow:

```
Submitted → Quoted → Quote Accepted → Awaiting Payment → Payment Verified
→ Design Approval → In Production → Ready for Pickup / Out for Delivery → Completed
```

Side states: `Rejected`, `Revision Requested`, `Expired`, `Cancellation Requested`, `Cancelled`, `Refunded`.

The detailed statuses, transitions, permissions and side effects are defined in [ORDER-FLOW.md](./ORDER-FLOW.md).

- Client sees the current status and a timeline of every change.
- Owner updates the status from the order page.

#### H. Order messages

- A message thread per order between client and owner, with attachments.

#### I. Notifications

- **Email** notifications on key events: new request, quote sent, quote accepted, proof uploaded, payment verified or rejected, status changed, cancellation and refund.
- In-app notification list.
- **SMS: prepared, not active in v1.**
  - Notifications go through one channel layer (email, in-app, SMS), so turning on SMS later needs no change to order logic.
  - An SMS provider interface exists with a disabled (no-op) implementation. A PH provider (for example Semaphore or a telco API) is plugged in later through environment settings.
  - SMS message templates are written alongside the email templates.
  - Clients' mobile numbers and SMS opt-in are collected from day one.
  - Owner can turn SMS on or off per event in settings once a provider is configured.

#### I2. Invoice and receipt (PDF)

- **Invoice:** generated when the client accepts the quote (or the order is confirmed for fixed-price orders). It shows the shop details, client, items, fees, discount, total, required down payment and payment instructions. A revised quote produces a new invoice version.
- **Payment receipt:** generated each time the owner verifies a payment. It shows the amount received, method, reference number, total paid so far and remaining balance.
- Both have their own running numbers (for example `INV-2026-0001`, `RCPT-2026-0001`), can be downloaded by the client and the owner, and are attached to the email notification.
- These documents are acknowledgment receipts for the shop's records and are labeled "This is not an official receipt." The shop is BIR-registered and keeps issuing BIR official receipts through its existing process; the official receipt number can be recorded on the payment (section F) and is printed on the system receipt when present.

#### J. Admin dashboard

- Counts per status, pending quotes and pending payment verifications.
- Order list with search and filters (status, product, date, client).
- Simple sales summary: verified payments per day or month.

### 5.2 Out of scope (v1)

- Mobile app (the Flutter app stays in the repo but is not developed for v1).
- Online payment gateway or automatic payment confirmation.
- Multiple businesses or marketplace. The system serves one shop.
- Issuing BIR official receipts or e-invoicing from the system (the shop issues them outside the system).
- Sending SMS (prepared only; see section I).
- Languages other than English; currencies other than PHP.
- In-browser design editor.
- Inventory and raw-material tracking.
- Courier integration.

## 6. Functional requirements summary

| ID    | Requirement                                                                  | Role   |
| ----- | ---------------------------------------------------------------------------- | ------ |
| FR-01 | Register, log in, verify email, reset password                               | Client |
| FR-02 | Manage products, options, pricing mode and down payment percentage           | Owner  |
| FR-02a| Manage shop settings: default down payment %, pickup details, delivery zones | Owner  |
| FR-03 | Browse the catalog and view product details                                  | Client |
| FR-04 | Submit a custom order request with design files                              | Client |
| FR-05 | Send a quotation with line items, fees and required down payment             | Owner  |
| FR-06 | Accept, reject or request changes on a quote                                 | Client |
| FR-07 | Upload a design proof; client approves or requests revision                  | Both   |
| FR-08 | Configure payment methods                                                    | Owner  |
| FR-09 | Upload proof of payment                                                      | Client |
| FR-10 | Verify or reject proof of payment                                            | Owner  |
| FR-11 | Update order status; record status timeline                                  | Owner  |
| FR-12 | Message thread per order with attachments                                    | Both   |
| FR-13 | Email and in-app notifications                                               | System |
| FR-14 | Dashboard, order filters and sales summary                                   | Owner  |
| FR-15 | Show estimated total for fixed-price and per-unit items, with auto-quote     | System |
| FR-16 | Generate invoice PDF on quote acceptance; receipt PDF per verified payment   | System |

## 7. Non-functional requirements

- **Platform:** responsive web, usable on phone browsers since most clients order from their phones.
- **Security:** role-based access; clients see only their own orders; uploaded files are private and served through short-lived signed URLs issued by the backend after an access check.
- **Locale:** English only. Currency PHP (₱), amounts stored as whole centavos. Time zone Asia/Manila.
- **File uploads:** 20 MB per file (configurable); allowed types PNG, JPG, PDF, SVG, AI, PSD. Proofs of payment: PNG, JPG, PDF.
- **File storage and retention:**
  - Files are kept in **private Supabase Storage buckets**, never on the web server's disk. Suggested buckets: `designs` (design files, reference images, mock-ups, message attachments), `payments` (proofs of payment and refund), `documents` (invoice and receipt PDFs), `products` (catalog photos; may be public).
  - Only the backend talks to Supabase Storage, using the service key kept in server environment variables. The browser never gets the service key; it receives signed URLs for upload and download.
  - Separate Supabase projects (or buckets) for development, staging and production.
  - Design files, reference images and mock-ups: kept for 1 year after the order is completed or cancelled, then deleted automatically. Period configurable by the owner.
  - Proofs of payment, proofs of refund, invoices and receipts: kept for 5 years, in line with BIR record-keeping.
  - Order records themselves are never deleted, only the files.
- **Audit:** every status change, quote and payment verification records who did it and when.
- **Availability:** deployed with the existing Docker Compose and nginx setup.
- **Observability:** Sentry and logging, as already set up in the template.

## 8. Technical approach

The system is built in this repository (`digital_crafter`), reusing its existing Turborepo monorepo:

| Layer     | Technology                                              |
| --------- | ------------------------------------------------------- |
| Web       | Next.js 16, Tailwind CSS, shadcn/ui (`apps/web`)        |
| Backend   | NestJS with oRPC, under `/v1` (`apps/backend`)          |
| Database  | Supabase Postgres, accessed with Drizzle ORM (`packages/db`) |
| Auth      | Better Auth (`packages/auth`), not Supabase Auth        |
| Contracts | Zod schemas in `packages/contracts`                     |
| Storage   | Supabase Storage (private buckets)                      |
| Email     | SMTP or transactional email provider                    |
| SMS       | Provider interface, disabled in v1                      |
| PDF       | Server-side PDF generation                              |
| Mobile    | `apps/mobile` (Flutter) stays in the repo, not developed in v1 |

Template demo modules (`todos`, `tickets`, `examples`) have been removed from web, backend, contracts and database ahead of feature work. The mobile app still carries its todos screen, which no longer has a backend.

### Supabase usage

Supabase provides two things only: the Postgres database and file storage. All business logic, auth and access control live in the NestJS backend.

- **Connection:** the backend connects with `DATABASE_URL` through Supabase's **session pooler** (works over IPv4). Migrations (`drizzle-kit`) use the same or the direct connection.
- **Schema changes:** made only through Drizzle migrations in `packages/db`, never through the Supabase dashboard.
- **Data API lockdown (security):** Supabase exposes tables in the `public` schema through its auto-generated REST API to anyone holding the project's anon key. Since the app does not use that API, it must be closed: disable the Data API for the project, **and** enable Row Level Security on every table with no policies (the backend connects as a privileged role and is not affected). A migration check will fail if a table lacks RLS.
- **Keys:** the Supabase service role key and database password live only in backend environment variables. The web app never receives them.
- **Environments:** one Supabase project each for staging and production. Local development uses the Supabase CLI (`supabase start`, runs in Docker) for a local Postgres and Storage, so the existing seed guards (local-host only) keep working.
- **Backups:** Supabase daily backups on the production project; point-in-time recovery to be considered once there is real order volume.
- The Postgres service in `docker-compose.yml` is replaced by the Supabase CLI for local development, and dropped from staging and production compose files.

### Draft data model

- `user`, `session` (Better Auth), with role (owner, staff, client), mobile number, SMS opt-in
- `staff_permission`
- `shop_settings` (name, address, contact, TIN, default down payment %, pickup details, delivery on/off, cash on delivery on/off, free revisions, revision fee, cancellation fee %, unpaid auto-cancel days, file retention days, SMS on/off per event)
- `delivery_zone` (name, fee, active)
- `client_address` (with delivery zone)
- `product` (pricing mode, base price or unit rate, down payment % override), `product_option`, `product_option_value` (price adjustment), `product_image`
- `order` (reference no., client, status, fulfillment, needed-by date, totals)
- `order_item` (product, selected options, quantity, notes)
- `order_file` (design, reference, mock-up, quote preview; with revision number)
- `order_charge` (extra revisions or other agreed extras added after quote acceptance)
- `quote`, `quote_line`
- `payment_method`
- `payment` (amount, method, reference no., proof file, status, verified by, BIR official receipt no.)
- `cancellation_request` (reason, requested by, decision, fee)
- `refund` (amount, method, reference no., proof file, recorded by)
- `invoice`, `receipt` (running number, PDF file, version)
- `order_status_history`
- `order_message`, `message_attachment`
- `notification` (channel: email, in-app, SMS; delivery status)
- `audit_log`

## 9. Deliverables

1. This TOR, agreed.
2. Final data model and order flow.
3. Web app: client portal and admin portal.
4. Backend API and database migrations.
5. Deployment to staging, then production.
6. Short user guide for the owner and clients.

## 10. Decisions and open questions

### 10.1 Decided

| #   | Topic        | Decision                                                                                                   |
| --- | ------------ | ---------------------------------------------------------------------------------------------------------- |
| D1  | Tenancy      | One shop.                                                                                                  |
| D2  | Pricing      | Fixed or per-unit prices for small/standard products; owner quote for the rest (section B).               |
| D3  | Down payment | Shop default %, overridable per product, adjustable per quote (section B).                                 |
| D4  | Fulfillment  | Pickup and delivery. Delivery fee configurable through delivery zones, overridable per quote (section C2). |
| D5  | Documents    | Both invoice and payment receipt PDFs (section I2).                                                        |
| D6  | Platform     | Web only for v1.                                                                                           |
| D7  | Payments     | Proof of payment only; no payment gateway.                                                                 |
| D8  | Accounts     | Account required; no guest orders.                                                                         |
| D9  | Staff        | Staff role in v1, with owner-set permissions (section A2).                                                 |
| D10 | Locale       | English only, PHP only.                                                                                    |
| D11 | Notifications| Email and in-app in v1; SMS prepared but not active (section I).                                           |
| D12 | BIR          | Shop is BIR-registered; official receipts issued outside the system, OR number recordable (sections F, I2).|
| D13 | Delivery zones | Configurable by the owner in admin settings (section C2).                                               |
| D14 | File storage | Supabase Storage private buckets; design files kept 1 year after order close, payment records and documents 5 years (section 7). |
| D15 | Cancellation | Cancellation and refund rules as in section F2.                                                            |
| D16 | Codebase     | Built in this repository (`digital_crafter`) on the existing monorepo.                                     |
| D17 | Database     | Supabase Postgres via Drizzle; Supabase Data API disabled and RLS on all tables (section 8).               |

### 10.2 Change log

| Version | Date       | Change                                                        |
| ------- | ---------- | ------------------------------------------------------------- |
| 0.1     | 2026-12-14 | First draft.                                                  |
| 0.2     | 2026-12-14 | One shop, pricing modes, down payment levels, delivery, PDFs. |
| 0.3     | 2026-12-14 | Accounts, staff, locale, SMS prep, BIR, cancellation.         |
| 1.0     | 2026-12-14 | Supabase Storage; all proposals approved.                     |
| 1.1     | 2026-12-14 | Supabase Postgres as database; this repo as codebase.         |
| 1.2     | 2026-12-14 | Mock-up timing, revision limit and fee, cash on delivery.     |
