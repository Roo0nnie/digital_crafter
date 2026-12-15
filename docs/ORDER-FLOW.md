# Order Flow: Digital Crafter

| Item    | Value                                      |
| ------- | ------------------------------------------ |
| Status  | Approved                                   |
| Version | 1.0                                        |
| Date    | 2026-12-14                                 |
| Source  | [TOR v1.1](./TOR.md), sections B, C–G, F2  |

This document defines every order status, who can move an order between them, what triggers each move, and what the system does as a result. It refines section 5.1 G of the TOR.

## 1. Design principle

An order has **one main status** (where it is in its life) plus **sub-records** with their own small states:

| Record                 | States                                                  |
| ---------------------- | ------------------------------------------------------- |
| Order                  | see section 2                                           |
| Quote                  | `draft`, `sent`, `accepted`, `rejected`, `changes_requested`, `expired`, `superseded` |
| Design proof (mock-up) | `pending_client`, `approved`, `revision_requested`      |
| Payment                | `pending_verification`, `verified`, `rejected`          |
| Cancellation request   | `pending`, `approved`, `declined`                       |
| Refund                 | recorded once sent (no states)                          |

This keeps the main status simple. For example, a pending cancellation request or a rejected payment proof does not replace the order's status; it shows as a badge on the order.

## 2. Order statuses

| Status             | Meaning                                                         | Waiting on     |
| ------------------ | --------------------------------------------------------------- | -------------- |
| `pending_review`   | Client submitted the request. Owner reviews design and details. | Owner          |
| `quoted`           | Quote sent. Client must accept, reject or ask for changes.      | Client         |
| `awaiting_payment` | Quote accepted, invoice issued. Down payment due.               | Client, then owner to verify |
| `in_design`        | Down payment verified. Owner prepares mock-up; client approves. | Owner / client |
| `in_production`    | Design approved. Item is being made.                            | Owner          |
| `ready_for_pickup` | Finished; client picks up at the shop.                          | Client         |
| `out_for_delivery` | Finished; on the way to the client.                             | Owner          |
| `completed`        | Handed over and fully paid. Final.                              | —              |
| `rejected`         | Owner declined the request (cannot do it). Final.               | —              |
| `expired`          | Quote passed its validity date without an answer. Final.        | —              |
| `cancelled`        | Cancelled by client or shop. Final (refund may follow).         | —              |

## 3. Diagram

```mermaid
stateDiagram-v2
    [*] --> pending_review: client submits
    pending_review --> quoted: owner sends quote
    pending_review --> awaiting_payment: owner confirms auto-quote unchanged
    pending_review --> rejected: owner rejects request

    quoted --> awaiting_payment: client accepts
    quoted --> pending_review: client requests changes
    quoted --> expired: validity date passes

    awaiting_payment --> in_design: down payment verified
    awaiting_payment --> cancelled: unpaid after N days

    in_design --> in_production: client approves mock-up / owner skips proof

    in_production --> ready_for_pickup: done, pickup
    in_production --> out_for_delivery: done, delivery

    ready_for_pickup --> completed: picked up, balance 0
    out_for_delivery --> completed: delivered, balance 0

    pending_review --> cancelled
    quoted --> cancelled
    in_design --> cancelled
    in_production --> cancelled

    completed --> [*]
    rejected --> [*]
    expired --> [*]
    cancelled --> [*]
```

## 4. Transitions

`Owner` below means the owner, or a staff member with the needed permission (TOR section A2).

| #   | From → To                                  | Who                | Trigger / conditions                                                                                                  | System does                                                                                   |
| --- | ------------------------------------------ | ------------------ | --------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------- |
| T1  | — → `pending_review`                       | Client             | Submits request. Email verified, at least one item, valid address if delivery.                                       | Reference number (`DC-2026-00001`). Auto-quote as `draft` if every item is fixed or per-unit priced. Notify owner. |
| T2  | `pending_review` → `quoted`                | Owner              | Sends quote: lines, fees, discount, down payment, validity date (default 7 days).                                    | Earlier quotes → `superseded`. Notify client.                                                  |
| T3  | `pending_review` → `awaiting_payment`      | Owner              | Confirms the auto-quote **without changing the price**. The client already agreed to that price when submitting.      | Quote → `accepted`. Invoice PDF. Notify client with payment instructions.                     |
| T4  | `pending_review` → `rejected`              | Owner              | Reason required.                                                                                                      | Notify client with reason.                                                                     |
| T5  | `quoted` → `awaiting_payment`              | Client             | Accepts the quote before its validity date.                                                                           | Quote → `accepted`. Invoice PDF. Notify owner and client.                                     |
| T5a | `quoted` → `in_design`                     | Client             | Same as T5 but required down payment is 0%.                                                                           | As T5; skips payment step.                                                                     |
| T6  | `quoted` → `pending_review`                | Client             | Asks for changes, with a comment.                                                                                     | Quote → `changes_requested`. Notify owner.                                                     |
| T7  | `quoted` → `cancelled`                     | Client             | Rejects the quote, reason optional.                                                                                   | Quote → `rejected`. Notify owner.                                                              |
| T8  | `quoted` → `expired`                       | System (daily job) | Validity date has passed.                                                                                             | Quote → `expired`. Notify client. Client may start a new request from it (copies the items).   |
| T9  | `awaiting_payment` → `in_design`           | Owner              | Verifies a payment, and total verified ≥ required down payment.                                                       | Receipt PDF. Notify client.                                                                    |
| T10 | `awaiting_payment` → `cancelled`           | System (daily job) | No verified payment and **no proof waiting for verification** after N days (default 7). Reminder sent 2 days before. | Notify client and owner.                                                                       |
| T11 | `in_design` → `in_production`              | Client / Owner     | Client approves the latest mock-up, **or** owner marks "print-ready, no proof needed".                                | Notify the other party.                                                                        |
| T12 | `in_production` → `ready_for_pickup`       | Owner              | Fulfillment is pickup.                                                                                                | Notify client with pickup details and balance due.                                             |
| T13 | `in_production` → `out_for_delivery`       | Owner              | Fulfillment is delivery. Allowed with a balance when cash on delivery is on (shop setting, default on); otherwise balance must be 0. | Notify client, including the amount to pay on arrival.                                         |
| T14 | `ready_for_pickup` / `out_for_delivery` → `completed` | Owner   | Handed over. **Balance must be 0**: a cash payment at pickup or delivery is recorded by the owner first (verified at once). | Receipt PDF for the last payment. Notify client. Starts the file retention clock.          |
| T15 | any open status → `cancelled`              | see section 7      | Cancellation rules.                                                                                                   | See section 7.                                                                                 |

Every transition writes an `order_status_history` row (from, to, who, when, note) and an `audit_log` row.

## 5. Quote rules

- One order can have many quotes over time; only the newest non-superseded one is live.
- A quote is fixed once sent. Changing it means sending a new one (the old one becomes `superseded`).
- An auto-quote (T1) is built from product prices and option adjustments, the delivery zone fee and the down payment percentages (TOR section B). If the owner changes any amount, it goes out as a normal quote (T2) and the client must accept again.
- Quote totals: `subtotal (lines) + fees (layout, rush, delivery) − discount = total`.
- Required down payment = Σ(line total × product %) + fees × shop default %, unless the owner overrides it on the quote. Rounded up to the whole peso.
- **Preview image (optional):** the owner may attach a low-resolution, watermarked preview to a quote to help the client decide. It is not the full mock-up and has no approval step.

## 5a. Design proof (mock-up) rules

- **Timing:** the full mock-up is made **after the down payment** (`in_design`). This protects the shop from unpaid design work and from clients taking the layout to another printer. The optional watermarked preview on the quote (section 5) covers clients who need to see something before paying.
- Owner can skip the proof for print-ready designs (T11).
- **Free revisions:** each order includes a set number of free mock-up revisions: shop default 3, overridable per product.
- **Extra revisions:** after the free ones run out, each further revision request adds a revision fee (shop setting, overridable per product) as an **order charge**. The client sees the fee and must confirm before the request is sent.
- **Order charges** are extra amounts added after the quote was accepted (extra revisions, or other agreed extras entered by the owner with a description). They raise the order total and balance; the invoice gets a new version. They do not change the required down payment.

## 6. Payment rules

- The client can upload a proof any time from `awaiting_payment` until `completed`, for any amount.
- The owner verifies (optionally entering the BIR official receipt number) or rejects (reason required). A rejected proof is kept; the client uploads a new one.
- `order total = accepted quote total + Σ order charges`, `paid = Σ verified payments`, `balance = order total − paid`.
- Overpayment is allowed but flagged to the owner; it is settled through a refund record.
- Cash payments taken by the owner (pickup, delivery) are entered by the owner and are verified on creation.
- Every verified payment generates a receipt PDF.

## 7. Cancellation and refund

Follows TOR section F2.

| Order status at the time                     | Client                                   | Owner                                 | Refund due                        |
| -------------------------------------------- | ---------------------------------------- | ------------------------------------- | --------------------------------- |
| `pending_review`, `quoted`, `awaiting_payment` with nothing verified | Cancels directly          | Cancels directly                      | None                              |
| `awaiting_payment` with partial payment verified, or `in_design` | Sends a cancellation request (reason required) | Approves or declines the request; may cancel directly | Paid − cancellation fee (shop %, adjustable per case) |
| `in_production`                              | Cannot cancel                            | Cancels directly                      | 0 by default; owner may set a partial refund |
| `ready_for_pickup`, `out_for_delivery`       | Cannot cancel                            | Cancels directly (for example, failed delivery) | Owner decides                     |
| Any, cancelled because the shop cannot fulfill | —                                     | Cancels with reason "shop"            | Full amount paid                  |

- While a cancellation request is `pending`, the order keeps its status and shows a "Cancellation requested" badge. Production work should pause.
- On cancel, the system computes the refund due. The order shows **Refund pending** until refund records add up to the amount due, then **Refunded**.
- Each refund record: amount, method, reference number, proof file, recorded by. Notify client.

## 8. Scheduled jobs

| Job                  | Runs  | Does                                                                     |
| -------------------- | ----- | ------------------------------------------------------------------------ |
| Quote expiry         | Daily | T8                                                                        |
| Unpaid reminder      | Daily | Email client 2 days before the unpaid cutoff                             |
| Unpaid auto-cancel   | Daily | T10                                                                       |
| File retention       | Daily | Deletes design files 1 year after close, payment files after 5 years (TOR section 7) |

## 9. Notifications per event

| Event                                  | Client | Owner / staff |
| -------------------------------------- | :----: | :-----------: |
| Request submitted (T1)                 | ✓      | ✓             |
| Quote sent (T2), order confirmed (T3)  | ✓      |               |
| Request rejected (T4)                  | ✓      |               |
| Quote accepted / changes / rejected    |        | ✓             |
| Quote expired                          | ✓      |               |
| Proof of payment uploaded              |        | ✓             |
| Payment verified / rejected            | ✓      |               |
| Unpaid reminder, auto-cancel           | ✓      | ✓ (cancel)    |
| Mock-up uploaded                       | ✓      |               |
| Mock-up approved / revision requested  |        | ✓             |
| In production, ready, out for delivery, completed | ✓ |            |
| Cancellation requested                 |        | ✓             |
| Cancellation approved / declined, refund recorded | ✓ |            |
| New message                            | ✓      | ✓             |

Channel: email and in-app in v1; SMS later, per the TOR section I.

## 10. Decisions

| #   | Topic             | Decision                                                                                                              |
| --- | ----------------- | --------------------------------------------------------------------------------------------------------------------- |
| O1  | Mock-up timing    | Full mock-up after down payment; optional watermarked preview on the quote (sections 5, 5a).                          |
| O2  | Revision limit    | Free revisions (default 3, per-product override); extra revisions add a configurable fee as an order charge (section 5a). |
| O3  | Cash on delivery  | Allowed; shop setting, default on (T13). Owner records the cash payment before completing (T14).                      |
| O4  | Unclaimed pickups | No abandonment rule. A `ready_for_pickup` order stays open until picked up. The admin order list shows how many days it has waited. |
