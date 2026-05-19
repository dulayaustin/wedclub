# Payment Terms for EventSupplier & EventVenue

## Context

Wedding suppliers and venues typically charge in installments — e.g. a reservation deposit, an interim payment 2 months before the event, and a final payment on event day. Today `EventSupplier` only has a single `actual_cost` field and `EventVenue` has no cost field at all. There is no way to record a payment schedule, which means users can't plan cash flow, can't see what's due when, and can't differentiate between deposits and balances.

We're introducing a reusable `PaymentTerm` model that:

- Attaches to any "payable" record (EventSupplier and EventVenue at launch, other models later).
- Captures each installment as: amount (percentage *or* fixed), offset (number + unit of days/weeks/months), direction (before/after), and anchor (event date or booked date).
- Computes the absolute due date and absolute amount on demand from the parent's total + the event's date.

Design decisions confirmed with the user:
- **Polymorphic** model (`payable_type` / `payable_id`) — reusability is a core requirement.
- **Nested rows in the main sheet form** with add/remove via a new Stimulus controller. Single submit persists the parent + all terms.
- **Add `actual_cost` to EventVenue** so percentages have a base on both sides.
- **No templates in v1** — defer until usage patterns emerge.

---

## Design overview

### Data model

A single polymorphic table `payment_terms`:

| Column | Type | Notes |
|---|---|---|
| `id` | bigint | PK |
| `payable_type` | string | "EventSupplier" / "EventVenue" |
| `payable_id` | bigint | parent id |
| `position` | integer | ordering within the parent (1, 2, 3…) |
| `description` | string | optional label, e.g. "Reservation", "Final payment" |
| `amount_type` | integer (enum) | `percentage: 0`, `fixed: 1` |
| `amount_value` | decimal(10,2) | percent (0–100) or currency amount, interpreted via `amount_type` |
| `offset_value` | integer | non-negative count |
| `offset_unit` | integer (enum) | `days: 0`, `weeks: 1`, `months: 2` |
| `offset_direction` | integer (enum) | `before: 0`, `after: 1` |
| `anchor` | integer (enum) | `event_date: 0`, `booked_date: 1` |
| `timestamps` | | |

Indexes: composite `(payable_type, payable_id, position)` for ordered lookup.

Same precision convention as the existing `actual_cost` field on `event_suppliers` (`decimal(10, 2)`).

### Reusability

A `Payable` concern (`app/models/concerns/payable.rb`) gets included into any model that should own payment terms. It provides:

- `has_many :payment_terms, -> { order(:position) }, as: :payable, dependent: :destroy`
- `accepts_nested_attributes_for :payment_terms, allow_destroy: true, reject_if: :all_blank`
- A default `payment_terms_total` method that returns `actual_cost || 0` (subclasses can override).
- A default `payment_terms_anchor_date(anchor)` method:
  - `anchor: :event_date` → `event.event_date`
  - `anchor: :booked_date` → falls back to whichever timestamp the host exposes (`booked_at` on EventSupplier, `created_at` otherwise — host can override).

`PaymentTerm` itself exposes:
- `due_date` — applies offset to the anchor date from the parent.
- `absolute_amount` — for `percentage`, returns `(amount_value / 100) * payable.payment_terms_total`; for `fixed`, returns `amount_value` directly.

This isolates the reusability surface to the concern; future hosts only need to `include Payable` and (optionally) override the two helper methods.

### Nested form UI

Inside the existing sheet form for EventSupplier / EventVenue, we render a "Payment terms" section that:

1. Lists existing terms (rows with editable inputs).
2. Has a hidden `<template>` element holding the markup for a fresh row.
3. Has an "Add payment term" button that clones the template and inserts it before the button.
4. Each row has a remove button. For persisted rows, the remove sets a hidden `_destroy` input and hides the row; for new rows, it just removes the DOM node.

A new Stimulus controller `nested-form` (`app/javascript/controllers/nested_form_controller.js`) handles all three actions. It uses a `__INDEX__` placeholder in the template, swapped for a monotonically-increasing index on insert. Existing RubyUI form components are reused for each field.

### Validation rules

On `PaymentTerm`:
- `amount_value`: presence, numericality `> 0`. When `amount_type == :percentage`, also `<= 100`.
- `offset_value`: presence, numericality `>= 0`.
- All enum columns: presence (enforced by enum declaration).

Soft check (warning, not blocker) — sum of percentage terms should equal 100. Surfaced as a flash/info notice in the form view; not a hard validation, so users can save in-progress schedules.

---

## Implementation phases

### Phase 1 — DB & models

Create migrations:
- `db/migrate/<ts>_create_payment_terms.rb` — the table above.
- `db/migrate/<ts>_add_actual_cost_to_event_venues.rb` — adds `decimal(10, 2)` column.

Create files:
- `app/models/payment_term.rb` — polymorphic belongs_to, enums, validations, `due_date` + `absolute_amount`.
- `app/models/concerns/payable.rb` — the concern described above.

Modify:
- `app/models/event_supplier.rb` — `include Payable`. Existing `actual_cost` already satisfies `payment_terms_total`. Override `payment_terms_anchor_date(:booked_date)` to use `booked_at`.
- `app/models/event_venue.rb` — `include Payable`. Add numericality validation on the new `actual_cost`.

### Phase 2 — Forms

Create:
- `app/javascript/controllers/nested_form_controller.js` — `add`, `remove`, with `template` and `target` data targets.
- `app/views/shared/payment_terms_fields.rb` — a Phlex partial component that renders one payment-term row's inputs given `(builder, index_marker:)`. Used by both EventSupplier and EventVenue forms, and by the template element.

Modify:
- `app/views/event_suppliers/form.rb` — render a "Payment terms" section between the existing fields and the submit button. Use Rails' `form.fields_for :payment_terms` for persisted/built rows. Include the hidden `<template>` with `index_marker: "__INDEX__"`. Add the "Add payment term" button wired to `nested-form#add`.
- `app/views/event_venues/form.rb` — same structure; also add the new `actual_cost` field next to the existing fields.

### Phase 3 — Controllers & services

Modify:
- `app/controllers/event_suppliers_controller.rb` — extend `event_supplier_params` to permit `payment_terms_attributes: [:id, :_destroy, :description, :amount_type, :amount_value, :offset_value, :offset_unit, :offset_direction, :anchor, :position]`.
- `app/controllers/event_venues_controller.rb` — same param expansion, plus `:actual_cost`.

`EventSuppliers::Create` and `EventVenues::Create` already pass params through to `new()` — `accepts_nested_attributes_for` handles building/destroying nested terms automatically inside the parent save. No service changes needed beyond the params plumbing.

For the index controller actions that show the upsert form (currently `index` builds an empty `EventSupplier`/`EventVenue`), build at least one empty `payment_term` so the form renders one starting row by default.

### Phase 4 — Display

Modify:
- `app/views/event_suppliers/row.rb` — under the cost cell, render a compact list (or count badge) of payment terms with their due dates and absolute amounts.
- `app/views/event_suppliers/show_content.rb` — full table of payment terms (description, amount, due date, status placeholder for future).
- `app/views/event_venues/row.rb` — show actual_cost + payment terms summary in the same compact style.

Format currency via the existing `"$#{'%.2f' % value}"` pattern (no Money gem in the codebase).

### Phase 5 — Tests

Add:
- `spec/factories/payment_terms.rb` with traits: `:percentage`, `:fixed`, `:before_event`, `:after_booked`.
- `spec/models/payment_term_spec.rb` — validations, `due_date` math under each (unit × direction × anchor) combination, `absolute_amount` for both amount types.
- `spec/models/concerns/payable_spec.rb` or coverage inside the host specs — confirms `payment_terms_total` falls back correctly and the destroy cascade works.
- `spec/system/event_suppliers/payment_terms_spec.rb` — Capybara: add a supplier with 3 nested terms, edit one, remove another, persist, reload, confirm.

Update:
- `spec/models/event_supplier_spec.rb` — has_many :payment_terms cascade.
- `spec/models/event_venue_spec.rb` — new actual_cost validation + has_many cascade.

---

## Critical files

**New:**
- `app/models/payment_term.rb`
- `app/models/concerns/payable.rb`
- `app/views/shared/payment_terms_fields.rb`
- `app/javascript/controllers/nested_form_controller.js`
- `db/migrate/<ts>_create_payment_terms.rb`
- `db/migrate/<ts>_add_actual_cost_to_event_venues.rb`
- `spec/factories/payment_terms.rb`
- `spec/models/payment_term_spec.rb`
- `spec/system/event_suppliers/payment_terms_spec.rb`

**Modified:**
- `app/models/event_supplier.rb`
- `app/models/event_venue.rb`
- `app/controllers/event_suppliers_controller.rb`
- `app/controllers/event_venues_controller.rb`
- `app/views/event_suppliers/form.rb`
- `app/views/event_venues/form.rb`
- `app/views/event_suppliers/row.rb`
- `app/views/event_suppliers/show_content.rb`
- `app/views/event_venues/row.rb`
- `spec/models/event_supplier_spec.rb`
- `spec/models/event_venue_spec.rb`

---

## Reused patterns

- **Sheet form pattern** (`CLAUDE.md`, `app/views/event_suppliers/form.rb`) — keep `sheet_mode` / `form_id` plumbing intact; nested rows live inside the same form.
- **`FormFieldError` always rendered** (per CLAUDE.md) — every nested-row field follows this rule too.
- **Service object pattern** (`app/services/event_suppliers/create.rb`) — no new services; existing ones work because `accepts_nested_attributes_for` does the heavy lifting on save.
- **Decimal precision** — `decimal(10, 2)` matches existing `actual_cost`.
- **Currency formatting** — `"$#{'%.2f' % value}"` pattern from `app/views/event_suppliers/row.rb:18`.
- **Stimulus controller registration** — auto-loaded from `app/javascript/controllers/` via the existing index.

---

## Verification

1. **Migrations apply cleanly:** `bin/rails db:migrate` then `bin/rails db:migrate:status`.
2. **Unit tests:** `bundle exec rspec spec/models/payment_term_spec.rb spec/models/event_supplier_spec.rb spec/models/event_venue_spec.rb`.
3. **System test:** `bundle exec rspec spec/system/event_suppliers/payment_terms_spec.rb` — exercises add/remove/edit in the browser.
4. **Manual end-to-end (per CLAUDE.md UI rule):** `bin/dev`, open an event, then:
   - Add an EventSupplier with `actual_cost = 10000`, 3 payment terms (50% reservation 6 months before event, 25% 2 months before event, 25% on event date). Confirm the row view shows three due dates and amounts ($5000, $2500, $2500).
   - Edit the supplier, remove the middle term, change the third to fixed $3000, save. Confirm persistence after reload.
   - Repeat the flow on EventVenue with `actual_cost = 50000` and a 30% / 70% schedule.
   - Confirm validation errors appear inline when an amount is 0 or a percentage exceeds 100, and that the sheet stays open on failure.
5. **Lint & security:** `bin/rubocop` and `bin/brakeman`.
