# Payments for Payment Terms & Payables

## Context

We just shipped `PaymentTerm` for `EventSupplier` and `EventVenue` — each term captures *what's due and when*. The next gap is recording *what's actually been paid*: deposits the user wired today, the cash they handed over at the venue tasting, the final balance settled on event day. Today there's no way to track these, and no place to store the receipt or invoice PDF that came with each transfer.

This is the "Pay" feature. A user opens an `EventSupplier`/`EventVenue` show page, sees their actual cost (and optionally a payment-term schedule), and can record one or more payments — each with a date, amount, method, reference, notes, and a receipt/invoice file.

Confirmed with the user:
- **Many payments per payable** — a single installment (or a whole supplier balance) can be paid in multiple transfers, each with its own date/amount/receipt. Status is *derived* from the sum of payments, not a stored flag.
- **Polymorphic payments** — a `Payment` attaches to a *payable* (`EventSupplier` or `EventVenue`), and **optionally** to a specific `PaymentTerm` within that payable. This handles the common case where a user hasn't bothered to set up terms — they can still record payments straight against `actual_cost`. When terms exist, allocating a payment to a term enables per-term status badges.
- **Receipts accept images and PDFs** — invoices are often PDFs. Stored via Active Storage (already configured, already used by `contract`/`packages`).
- **One receipt per payment** — `has_one_attached :receipt`. Multiple receipts are modeled as multiple payments.

---

## Design overview

### Data model — new `payments` table

| Column | Type | Notes |
|---|---|---|
| `id` | bigint | PK |
| `payable_type` | string | `null: false` — "EventSupplier" / "EventVenue" |
| `payable_id` | bigint | `null: false` |
| `payment_term_id` | bigint | **nullable** — optional allocation to a specific term within the payable |
| `amount` | decimal(10, 2) | `null: false` — matches existing money precision |
| `paid_at` | date | `null: false` — when the payment was actually made (not created_at) |
| `payment_method` | string | optional — e.g. "Bank transfer", "Cash", "Credit card", "Zelle". Free string (no enum) so users aren't constrained while patterns shake out |
| `paid_by` | string | optional — who made the transaction (e.g. "Bride", "Groom", "Bride's parents", "John Smith"). Free string — payers vary widely (couple, parents, in-laws, gifts) and aren't a fixed set |
| `reference` | string | optional — transaction id, receipt number, check number, etc. |
| `notes` | text | optional — free-form |
| `timestamps` | | |

Indexes:
- `(payable_type, payable_id, paid_at)` — list a payable's payment history in order.
- `(payment_term_id)` — list a term's payments; partial index where `payment_term_id IS NOT NULL` is fine.

**Naming notes:**
- `payment_method` *not* `method` — `method` would shadow `Object#method` since Rails generates attribute readers, and Brakeman/Rubocop will flag it.
- `reference` *not* `reference_id` — `_id` in Rails conventionally means a foreign key; this is just a free-text identifier.

Plus an Active Storage attachment for `receipt` (no schema column needed — uses `active_storage_attachments`).

**Why store `payable` *and* `payment_term_id` redundantly?** Because `EventSupplier#payments` then resolves to a single indexed query — no `UNION` between "payments directly against the supplier" and "payments allocated to one of the supplier's terms". The redundancy is enforced by a model-level validation that, when `payment_term_id` is set, its term's payable matches.

### `Payment` model

```ruby
class Payment < ApplicationRecord
  belongs_to :payable, polymorphic: true
  belongs_to :payment_term, optional: true
  has_one_attached :receipt

  validates :amount,  presence: true, numericality: { greater_than: 0 }
  validates :paid_at, presence: true
  validate  :payment_term_matches_payable
  validate  :receipt_content_type, if: -> { receipt.attached? }

  before_validation :sync_payable_from_term, if: -> { payment_term && payable.nil? }

  private

  def sync_payable_from_term
    self.payable = payment_term.payable
  end

  def payment_term_matches_payable
    return if payment_term.nil?
    return if payment_term.payable_type == payable_type && payment_term.payable_id == payable_id
    errors.add(:payment_term, "must belong to the same payable")
  end

  def receipt_content_type
    allowed = %w[image/jpeg image/png image/gif image/webp image/heic application/pdf]
    return if allowed.include?(receipt.content_type)
    errors.add(:receipt, "must be an image or PDF")
  end
end
```

### `Payable` concern additions

Add to `app/models/concerns/payable.rb` (already included by `EventSupplier` and `EventVenue`):

```ruby
has_many :payments, as: :payable, dependent: :destroy

def paid_amount
  payments.sum(:amount)
end

def remaining_amount
  total = payment_terms_total
  return nil if total.blank?
  total - paid_amount
end

def payment_status
  return :unpaid if payments.none?
  total = payment_terms_total
  return :paid if total.present? && paid_amount >= total
  :partial
end
```

`payment_terms_total` already exists on the concern (returns `actual_cost || 0`), so these helpers work whether or not the user has set up payment terms.

### `PaymentTerm` additions

Add to `app/models/payment_term.rb`:

```ruby
has_many :payments, dependent: :destroy

def paid_amount
  payments.sum(:amount)
end

def remaining_amount
  total = absolute_amount
  return nil if total.blank?
  total - paid_amount
end

def payment_status
  return :unpaid if payments.none?
  total = absolute_amount
  return :paid if total.present? && paid_amount >= total
  :partial
end
```

Same shape as the concern's helpers, but scoped to the term's own absolute amount. `payment_status` returns symbols (not an enum) since it's derived. The view maps symbols → badge variants.

### Routes

Add to `config/routes.rb`:

```ruby
resources :event_suppliers, only: [...existing...] do
  resources :payments, only: [:create], module: :event_suppliers
end
resources :event_venues, only: [...existing...] do
  resources :payments, only: [:create], module: :event_venues
end
resources :payment_terms, only: [] do
  resources :payments, only: [:create], module: :payment_terms
end
resources :payments, only: [:update, :destroy]
```

This gives three create paths (parent-scoped) and shared update/destroy:
- `POST /event_suppliers/:event_supplier_id/payments` — record against a supplier directly (no term).
- `POST /event_venues/:event_venue_id/payments` — record against a venue directly (no term).
- `POST /payment_terms/:payment_term_id/payments` — record against a specific term.
- `PATCH /payments/:id` — edit (fix amount, replace receipt).
- `DELETE /payments/:id` — remove.

The three nested `create` actions can be three thin controllers under matching namespaces, *or* a single `PaymentsController#create` that branches on which parent param is present. Pick the single-controller approach to keep the surface small — see below.

### Controller — `PaymentsController`

New file `app/controllers/payments_controller.rb`:

- `before_action :require_account, :require_event`
- `create`: locate the parent (supplier, venue, or payment term) from whichever param is present, verify it scopes to `current_event`, build payment via `parent_scope.payments.new(payment_params)` (which auto-sets `payable` for the supplier/venue case; for the term case, `before_validation :sync_payable_from_term` handles it). Save, respond with Turbo Streams that replace the affected DOM regions. On failure, replace the payment form with errors and `status: :unprocessable_content`.
- `update`/`destroy`: load `Payment` then verify `payment.payable.event_id == current_event.id`. Same Turbo Stream pattern.

Sketch:

```ruby
def create
  parent = find_parent           # EventSupplier | EventVenue | PaymentTerm, scoped to current_event
  @payment = parent.payments.new(payment_params)
  if @payment.save
    # Turbo Streams: replace the payments section + (if term) the affected term card
  else
    # Replace the form with status: :unprocessable_content
  end
end

private

def find_parent
  if params[:event_supplier_id]
    current_event.event_suppliers.find(params[:event_supplier_id])
  elsif params[:event_venue_id]
    current_event.event_venues.find(params[:event_venue_id])
  elsif params[:payment_term_id]
    PaymentTerm.find(params[:payment_term_id]).tap do |term|
      raise ActiveRecord::RecordNotFound unless term.payable&.event_id == current_event.id
    end
  end
end
```

No service object — the create is a single `payment.save` with no orchestration. Matches the "extract only when complex" rule from `CLAUDE.md`.

### View changes

**Refactor `app/views/event_suppliers/show_content.rb` and `app/views/event_venues/show_content.rb`** to surface payment information in two sections:

1. **Payment summary header** (always shown if `actual_cost` is set):
   - "Paid $X of $Y" running total with status badge (unpaid / partial / paid) computed from `@event_supplier.payment_status`.
   - "Record payment" `Sheet` trigger button — opens `Views::Payments::Form` with `payable: @event_supplier`, no `payment_term`. Use this when the user has no terms set up, or for ad-hoc payments not tied to a specific installment.

2. **Payment terms section** (only if terms exist) — replace the read-only `Table` with a stack of *payment-term cards*. Each card:
   - DOM id `payment-term-#{term.id}` so Turbo Streams can replace it after a payment change.
   - Header row: description, due date, `Badge(variant: …)` showing term status, "$paid / $due" running total.
   - A small inline list of `term.payments` ordered by `paid_at`, each row showing: amount, date, payment method + reference + paid_by (if present, as muted subtitle e.g. "Bank transfer · TXN-12345 · Bride's parents"), notes (truncated), receipt link (if attached), and `Edit` / `Delete` actions.
   - `Sheet` trigger button "Record payment" that opens `Views::Payments::Form` pre-populated with `payment_term: term`, `amount: term.remaining_amount`, `paid_at: Date.current`.

3. **Unallocated payments section** (only if there are payments with `payment_term_id = nil` while terms exist) — small list of payments that weren't allocated to any term. Edit/delete actions inline. If no terms exist at all, all payments live under the summary header as the primary list.

**New `app/views/payments/form.rb`** — Phlex view, mirrors the EventSupplier form pattern:

- `enctype: "multipart/form-data"`
- `sheet_mode:` + `form_id:` + `data-controller="turbo-sheet"` + `data-action="turbo:submit-end->turbo-sheet#closeOnSuccess"`
- Hidden fields wiring the parent: either `payment_term_id` (if term-scoped) or relies on the URL containing the supplier/venue id.
- Fields: `amount` (number, step 0.01), `paid_at` (date), `payment_method` (text input, optional, placeholder "e.g. Bank transfer"), `paid_by` (text input, optional, placeholder "e.g. Bride's parents"), `reference` (text input, optional, placeholder "Transaction ID, receipt #, etc."), `notes` (textarea, optional), `receipt` (file input, `accept: "image/*,application/pdf"`).
- Shows existing receipt (link + filename) on edit, with "replace below" hint — exact pattern from `app/views/event_suppliers/form.rb:140-157`.
- `FormFieldError` rendered for every field (CLAUDE.md rule).
- On failure, controller returns `status: :unprocessable_content` and the sheet stays open.

**Small additions to `row.rb` views** (optional but useful): under the cost cell on `app/views/event_suppliers/row.rb` and `app/views/event_venues/row.rb`, show a compact "Paid X / Y" badge. Skip if it bloats the row.

### Status badge mapping

In show_content (or a small helper):

```ruby
def payment_status_variant(status)
  case status
  when :paid    then :default       # green-ish per RubyUI default
  when :partial then :secondary
  when :unpaid  then :outline
  end
end
```

---

## Reused patterns

- **Polymorphic `payable`** — same shape as `PaymentTerm` (`app/models/payment_term.rb:22`). Same `Payable` concern, same parents.
- **Active Storage attachment** — same `has_one_attached` / file Input pattern as `contract` on `EventSupplier` (`app/models/event_supplier.rb:33`, `app/views/event_suppliers/form.rb:140-157`). `rails_blob_path(receipt, disposition: :attachment)` for download links.
- **Sheet form + Turbo close-on-success** — `app/javascript/controllers/turbo_sheet_controller.js` and the `sheet_mode` / `form_id` form convention.
- **`FormFieldError` always rendered** — CLAUDE.md rule.
- **Turbo Stream replace of a DOM-id'd region after create/update/destroy** — same shape as `EventSuppliersController#update` (`app/controllers/event_suppliers_controller.rb:58-87`).
- **AlertDialog confirmation for destroy** — same pattern as `app/views/event_suppliers/row.rb:48-72` for "Delete payment".
- **Decimal precision `decimal(10, 2)`** — matches `actual_cost` and `payment_terms.amount_value`.
- **Currency formatting via `number_to_currency`** — already used in `show_content.rb:42, 112`.

---

## Critical files

**New:**
- `db/migrate/<ts>_create_payments.rb`
- `app/models/payment.rb`
- `app/controllers/payments_controller.rb`
- `app/views/payments/form.rb`
- `spec/factories/payments.rb`
- `spec/models/payment_spec.rb`
- `spec/system/payments_spec.rb`

**Modified:**
- `app/models/concerns/payable.rb` — `has_many :payments`, `paid_amount`, `remaining_amount`, `payment_status`
- `app/models/payment_term.rb` — `has_many :payments`, term-scoped `paid_amount`, `remaining_amount`, `payment_status`
- `config/routes.rb` — payment routes (nested under suppliers, venues, terms; plus shared update/destroy)
- `app/views/event_suppliers/show_content.rb` — payment summary header + per-term cards + unallocated section + Record actions
- `app/views/event_venues/show_content.rb` — same
- `spec/models/payment_term_spec.rb` — cover new computed methods + cascade
- `spec/models/event_supplier_spec.rb` and `spec/models/event_venue_spec.rb` (or a concern spec) — cover concern-level helpers and cascade

---

## Implementation phases

### Phase 1 — DB & model

1. Migration creating `payments` table (columns above) with FKs and indexes. `payment_term_id` nullable; `payable_type`/`payable_id` not null.
2. `Payment` model with polymorphic `payable`, optional `payment_term`, validations, content-type guard, and `sync_payable_from_term`.
3. Extend `Payable` concern with `has_many :payments` and the three derived methods.
4. Extend `PaymentTerm` with `has_many :payments` and term-scoped derived methods.

### Phase 2 — Controller & routes

5. `PaymentsController` with `create`/`update`/`destroy`, scoping via `current_event` regardless of which parent was supplied, returning Turbo Streams that replace the affected `payment-term-<id>` region and the payment-summary region.
6. Routes as described.

### Phase 3 — Views

7. Build `Views::Payments::Form` (sheet-mode, file input, parent wiring).
8. Refactor both `show_content.rb` files: payment summary header (with Record button) + payment-term cards (each with status badge, paid-so-far running total, inline payments list with receipt link + edit/delete, and per-term Record button) + unallocated payments group.

### Phase 4 — Tests

9. `spec/models/payment_spec.rb` — validations (amount > 0, paid_at presence, receipt content type, payment_term/payable consistency), polymorphic association, receipt attaches, `sync_payable_from_term`.
10. Extend `spec/models/payment_term_spec.rb` — `paid_amount`, `remaining_amount`, `payment_status` across (no payments / partial / equal / overpaid / percentage term with nil total) cases; cascading destroy.
11. Extend host specs (or add a Payable concern spec) — concern-level `paid_amount`, `remaining_amount`, `payment_status`, including the case where the host has *no* terms (payments attach directly to the payable).
12. `spec/system/payments_spec.rb` — Capybara:
    - Path A (no terms): open a supplier with `actual_cost = 5000` and no terms, record a $2000 payment with a PDF receipt, see "Paid $2,000 of $5,000" + Partial badge.
    - Path B (with terms): record a payment against a specific term, see term status flip to Partial, then to Paid after a second payment.
    - Edit one payment to change amount, confirm status recomputes.
    - Delete a payment (AlertDialog confirmation), confirm receipt is gone from storage and status reverts.

---

## Verification

1. **Migrations apply cleanly:** `bin/rails db:migrate` then `bin/rails db:migrate:status`.
2. **Unit tests:** `bundle exec rspec spec/models/payment_spec.rb spec/models/payment_term_spec.rb spec/models/event_supplier_spec.rb spec/models/event_venue_spec.rb`.
3. **System test:** `bundle exec rspec spec/system/payments_spec.rb`.
4. **Manual end-to-end** (per CLAUDE.md UI rule — `bin/dev`, then in the browser):
   - **No-terms path**: Open an `EventSupplier` with `actual_cost = 10000` and **zero payment terms**. Click "Record payment" on the summary, enter $4000, upload a PDF, save. Confirm sheet closes, header reads "Paid $4,000 of $10,000", status badge is "Partial", receipt link works.
   - **Terms path**: Open another `EventSupplier` with `actual_cost = 10000` and three terms (50% / 25% / 25%). On the first term ($5000), click "Record payment", enter $3000, upload an image, save. Confirm term card flips to "Partial", "Paid $3,000 of $5,000" on that card.
   - Record a second $2000 payment against the same term. Term flips to "Paid". Header running total reflects $5,000 of $10,000.
   - Edit one payment to $1500, confirm both the term card and the header recompute.
   - Delete a payment (AlertDialog confirmation), confirm status reverts and the receipt is gone from storage.
   - Repeat the no-terms path once on an `EventVenue` to confirm the polymorphic path works on both parents.
5. **Lint & security:** `bin/rubocop` and `bin/brakeman`.
