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

### Sheet forms with Turbo

Create/edit forms are embedded in RubyUI `Sheet` components on the index page rather than separate `new`/`edit` routes. The controller only needs `index`, `create`, `update`, and `destroy` — `new` and `edit` actions are not used.

**How it works:**

1. The form view (`Views::Resource::Form`) accepts `sheet_mode: true` and a `form_id:`. In sheet mode it sets `data-controller="turbo-sheet"` and `data-action="turbo:submit-end->turbo-sheet#closeOnSuccess"` on the form, which closes the sheet on success.

2. The Stimulus controller (`turbo_sheet_controller.js`) handles close-on-success by walking up to the `ruby-ui--sheet-content` element and removing it.

3. On success the controller responds with `turbo_stream` actions to update the table in place (append new row, replace updated row, remove deleted row). On failure it replaces the form element to show server-side validation errors **and must return `status: :unprocessable_entity`** so Turbo's `turbo:submit-end` fires with `detail.success = false` and the sheet stays open.

4. `FormFieldError` must **always** be rendered (not conditionally) for every form field, even when there are no errors. RubyUI's `form-field` Stimulus controller needs the error target element present in the DOM to display client-side HTML5 validation messages. The component has `empty:hidden` so it's invisible when there's no message.

5. Row views that embed an edit sheet should fetch their own categories (or related data) via the model association (e.g. `guest.event.guest_categories`) rather than accepting them as constructor arguments passed down from the index view.
