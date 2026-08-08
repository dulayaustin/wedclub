# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

**Setup:**
```bash
bin/setup          # Install deps, prepare DB, start dev server
bin/setup --reset  # Same but resets the database
```

**Development:**
```bash
bin/dev            # Start all processes (web server + Tailwind watcher)
```

**Testing:**
```bash
bundle exec rspec               # Run all tests
bundle exec rspec spec/models/  # Run a specific directory
bundle exec rspec spec/models/guest_spec.rb  # Run a single file
```

**Linting & Security:**
```bash
bin/rubocop           # Lint Ruby code (omakase style)
bin/brakeman          # Static security analysis
bin/bundler-audit     # Check gems for vulnerabilities
bin/importmap audit   # Check JS dependencies for vulnerabilities
```

## Architecture

**Stack:** Rails 8.1, PostgreSQL, Tailwind CSS, Hotwire (Turbo + Stimulus), importmap (no Node/bundler), Phlex views, RubyUI components.

**View layer (Phlex-based):** Views are Ruby classes, not ERB templates. The hierarchy is:
- `Components::Base < Phlex::HTML` — base for all components, includes `RubyUI` and route helpers
- `Views::Base < Components::Base` — base for all page views

All components live in `app/components/`. RubyUI components (buttons, forms, tables, badges, etc.) are in `app/components/ruby_ui/` and are auto-included in every component/view via `include RubyUI` in `Components::Base`.

**Background jobs/cache/cable:** All backed by PostgreSQL via `solid_queue`, `solid_cache`, `solid_cable` — no Redis needed.

**Testing:** RSpec with FactoryBot, Faker, Shoulda Matchers, and Capybara for system tests. Factories in `spec/factories/`.

**Deployment:** Kamal (Docker-based). Config in `config/deploy.yml`.

## Patterns

### Naming

Use full, descriptive names for variables, method parameters, and block arguments — **do not abbreviate**. Prefer `attachment` over `att`, `record` over `rec`, `payment_term` over `pt`, `event_venue` over `ev`. Block variables get the full noun (`contracts.each do |contract|`), never a truncation. The only exceptions are established domain idioms that are already unambiguous as short forms (e.g. `id`, `io`, `db`, `url`, `params`).

### Sheet forms with Turbo

Create/edit forms are embedded in RubyUI `Sheet` components on the index page rather than separate `new`/`edit` routes. The controller only needs `index`, `create`, `update`, and `destroy` — `new` and `edit` actions are not used.

**How it works:**

1. The form view (`Views::Resource::Form`) accepts `sheet_mode: true` and a `form_id:`. In sheet mode it sets `data-controller="turbo-sheet"` and `data-action="turbo:submit-end->turbo-sheet#closeOnSuccess"` on the form, which closes the sheet on success.

2. The Stimulus controller (`turbo_sheet_controller.js`) handles close-on-success by walking up to the `ruby-ui--sheet-content` element and removing it.

3. On success the controller responds with `turbo_stream` actions to update the table in place (append new row, replace updated row, remove deleted row). On failure it replaces the form element to show server-side validation errors **and must return `status: :unprocessable_entity`** so Turbo's `turbo:submit-end` fires with `detail.success = false` and the sheet stays open.

4. `FormFieldError` must **always** be rendered (not conditionally) for every form field, even when there are no errors. RubyUI's `form-field` Stimulus controller needs the error target element present in the DOM to display client-side HTML5 validation messages. The component has `empty:hidden` so it's invisible when there's no message.

5. Row views that embed an edit sheet should fetch their own categories (or related data) via the model association (e.g. `guest.event.guest_categories`) rather than accepting them as constructor arguments passed down from the index view.

### Service objects for complex controller actions

When a controller action grows complex — multiple conditional branches, early returns, nested saves, or business logic that doesn't belong in a model — extract that logic into a service object under `app/services/<resource>/<verb>.rb`. Common triggers: creating more than one model, orchestrating conditional side effects, or any action where the controller is doing more than "call save, respond". Use the `Result = Data.define(:success, ...)` pattern with a `success?` helper so the controller only branches on success/failure.

```ruby
module MyResource
  class Create
    Result = Data.define(:success, :record) do
      def success? = success
    end

    def initialize(params:)
      @params = params
    end

    def call
      record = MyModel.new(@params)
      if record.save
        Result.new(success: true, record: record)
      else
        Result.new(success: false, record: record)
      end
    end
  end
end
```

The controller receives pre-filtered params (from its own `*_params` private methods) and passes them in — services never access `params` directly. Always return all built objects in the Result even on failure so the controller can re-render forms with validation errors. See `app/services/accounts/create.rb` and `app/services/event_venues/create.rb` for reference.

### Schema annotation on models

Every model file carries a `# == Schema Information` comment block above the
class definition, documenting the table's columns, indexes, and foreign keys.
These blocks are generated by the **`annotaterb` gem** (development group) —
don't edit them by hand.

- They regenerate automatically after `db:migrate` (a rake hook in
  `lib/tasks/annotate_rb.rake`).
- To refresh manually, run `bundle exec annotaterb models`.
- Configuration lives in `.annotaterb.yml`. Scope is **models only**
  (`exclude_tests` / `exclude_factories` are `true`); specs and factories are
  not annotated. Columns are classified-sorted (regular columns, then
  timestamps, then foreign-key `_id` columns).

### Polymorphic references in migrations

When adding a polymorphic association in a migration, use `t.references` (or `add_reference`) with `polymorphic: true` rather than declaring the `_id` and `_type` columns separately.

```ruby
t.references :payable, polymorphic: true, null: false
```

### Datetime and timezone handling

The app serves Philippine wedding planners today but is architected for multi-timezone (destination weddings, international expansion). The convention:

**Storage**
- All `datetime` columns are stored in UTC (Rails default). Do not change `config.active_record.default_timezone`.
- `config.time_zone = "Asia/Manila"` is the app-wide display/parsing default for datetimes outside an account scope (e.g. `users.created_at`).
- `accounts.time_zone` (IANA string, default `"Asia/Manila"`) is the **source of truth** for every account- and event-scoped datetime: `event_venues.start_at/end_at/booked_at/cancelled_at`, `event_suppliers.booked_at/cancelled_at`, etc. `Event` delegates `time_zone` (and `in_zone`) to its account, so `event.time_zone` and `record.time_zone` continue to work at every call site. A 4pm wedding in Manila is always 4pm in Manila, regardless of viewer or server location.
- Pure dates (`payment_terms.due_date`, `payments.paid_at`) stay as `date` columns — they're calendar-local and need no zone conversion.

**Parsing user input**
- `ApplicationController` has an `around_action :use_event_time_zone` that wraps every request in `Time.use_zone(current_event.time_zone)` (which resolves through the delegation to the account). This makes `datetime-local` form inputs parse in the account's zone automatically — no per-controller wrapping needed.
- Outside a controller (e.g. background jobs), call `account.in_zone { ... }` — or `event.in_zone { ... }`, which delegates — to get explicit zone scope.

**Display**
- Never raw `strftime` an event datetime in a view. Use the helpers in `app/helpers/datetime_formatting.rb` (auto-included in `Components::Base`):
  - `format_event_datetime(value, zone: record.time_zone)` — date + time with zone label (e.g. `"Jun 6, 2026 4:00 PM PHT"`)
  - `format_event_date(value, zone: record.time_zone)` — date only
  - Both take an explicit `zone:` so the timezone dependency is visible at every call site.
- `Payable` (and the polymorphic `PaymentTerm`/`Payment`) define `#time_zone` that delegates through to the event, which in turn delegates to the account, so any payable record can be passed as `zone: record.time_zone`.
- The IANA tz database labels `Asia/Manila` as `PST`, which collides with US Pacific. `DatetimeFormatting::ZONE_ABBREVIATION_OVERRIDES` maps it to `PHT`. Add entries here if other zones need cleaner labels.

**Form inputs**
- Date and datetime entry always uses the browser's **native** inputs — `Input(type: :date, ...)` and `Input(type: "datetime-local", ...)`. There is no custom calendar/date-picker component; don't reintroduce one.
- Both must render `value` from the zone-converted time, not raw UTC:
  ```ruby
  value: @record.start_at&.in_time_zone(@record.time_zone)&.strftime("%Y-%m-%dT%H:%M")  # datetime-local
  value: @record.booked_at&.in_time_zone(@record.time_zone)&.to_date&.to_s              # date
  ```
  Otherwise a 4pm-Manila event prefills as `08:00` (the UTC equivalent).
- In system specs, fill native date inputs with a `Date` object (`fill_in(id, with: Date.new(2026, 10, 15))`), not an ISO string — Capybara types raw keystrokes into the browser's segmented field otherwise.

**JS controllers doing date math**
- Pass dates pre-converted to the event zone from the Phlex view (`.in_time_zone(zone).to_date.iso8601`). JS itself stays zone-naive — see `app/javascript/controllers/due_date_override_controller.js` and the `anchor_value` helper in `app/views/payment_terms/form.rb` for the pattern.
