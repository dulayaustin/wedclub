# wedclub

A wedding organizer app **for couples to plan their own wedding**. A couple signs up, creates their wedding (an **event**), and manages everything that goes into the big day
from one place: the **guest list**, the **venues**, the **suppliers/vendors**, and the
**money** — contracts, payment schedules, and recorded payments.

The app is built today for Philippine couples (defaults: `PHP` currency, `Asia/Manila`
timezone) but is architected for multi-currency, multi-timezone destination weddings from the
ground up.

---

## Table of contents

- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Day-to-day commands](#day-to-day-commands)
- [Domain model](#domain-model)
- [Accounts, events & sessions](#accounts-events--sessions)
- [Architecture & conventions](#architecture--conventions)
- [Testing](#testing)
- [Linting & security](#linting--security)
- [Deployment](#deployment)
- [Where to find things](#where-to-find-things)
- [License](#license)

---

## Tech stack


| Concern         | Choice                                                               |
| --------------- | -------------------------------------------------------------------- |
| Framework       | **Rails 8.1**                                                        |
| Language        | **Ruby 4.0.1** (see `.ruby-version`)                                 |
| Database        | **PostgreSQL**                                                       |
| Views           | **Phlex** (Ruby view classes — *no ERB*) + **RubyUI** components     |
| CSS             | **Tailwind CSS** (via `tailwindcss-rails`, no Node build)            |
| JS              | **Hotwire** (Turbo + Stimulus) over **importmap** (no Node/bundler)  |
| Auth            | **Devise**                                                           |
| Background jobs | **Solid Queue** (Postgres-backed)                                    |
| Cache           | **Solid Cache** (Postgres-backed)                                    |
| WebSockets      | **Solid Cable** (Postgres-backed)                                    |
| File storage    | **Active Storage** (contracts, packages, receipts) — S3 in production, local disk in development |
| Asset pipeline  | **Propshaft**                                                        |
| Web server      | **Puma**, fronted by **Thruster** in production                      |
| Deployment      | **Kamal** (Docker)                                                   |
| Testing         | **RSpec** + FactoryBot + Faker + Shoulda Matchers + Capybara/Cuprite |


> **No Redis, no Node.** Jobs/cache/cable all run on Postgres, and JS is served via
> importmaps. The only services you need locally are Ruby and PostgreSQL.

---

## Getting started

### Recommended: Dev Container

This repo ships a fully configured **[Dev Container](https://containers.dev/)**
(`.devcontainer/`), and it's the recommended way to develop. You get Ruby 4.0.1, a Postgres 16
service, the GitHub CLI, Node + Chromium (for Playwright), and Active Storage tooling — all
preinstalled and version-matched, with no manual setup on your host.

1. Install [Docker](https://www.docker.com/) and VS Code with the
  **Dev Containers** extension (or use a GitHub Codespace).
2. Open the repo in VS Code and run **"Dev Containers: Reopen in Container"**.
3. The container builds and runs `bin/setup --skip-server` automatically
  (`postCreateCommand`), so gems are installed and the DB is prepared by the time it opens.
4. Start the app with `bin/dev`. Ports **4000** (web), **5432** (Postgres), and **8025**
  (Mailpit web UI — see [Local email](#local-email-mailpit)) are forwarded to your host.

Postgres runs as a separate `postgres` service (reachable at host `postgres`, the `DB_HOST`
env var); there's nothing to install or start yourself.

Not using VS Code? See [docs/devcontainer-without-vscode.md](docs/devcontainer-without-vscode.md)
for running it with the Dev Container CLI.

### Alternative: local setup

If you'd rather not use the Dev Container, you'll need:

- Ruby **4.0.1** (use `rbenv`/`asdf`/`mise` against `.ruby-version`)
- PostgreSQL running locally
- A C toolchain for native gems (`pg`, `bootsnap`, etc.)

Then run first-time setup:

```bash
bin/setup            # installs gems, prepares the DB, and boots the dev server
bin/setup --reset    # same, but drops & recreates the database first
```

`bin/setup` runs `bundle install`, `bin/rails db:prepare`, clears logs/tmp, and then starts
`bin/dev`.

### Running the app

```bash
bin/dev              # starts Puma + the Tailwind watcher (see Procfile.dev)
```

The app boots at [http://localhost:4000](http://localhost:4000). Sign up via the Devise registration flow — that path
also bootstraps the couple's first account and wedding (see
`[Registrations::Create](app/services/registrations/create.rb)`).

### Local email (Mailpit)

In development, mail is **not** sent to real inboxes — it's captured by
[Mailpit](https://mailpit.axllent.org/), a local SMTP catcher with a web UI. Mailpit is
preinstalled in the Dev Container and started automatically as the `mail` process in
`Procfile.dev`, so a plain `bin/dev` is all you need.

- **View caught mail** at [http://localhost:8025](http://localhost:8025) (port forwarded by the Dev Container).
- The app delivers via SMTP to `localhost:1025` (Mailpit's SMTP port); see
`config/environments/development.rb`.
- Trigger any mailer — sign up, reset a password, etc. — and the message shows up instantly in
the Mailpit UI. Nothing leaves your machine.

> If you run `bin/rails server` directly instead of `bin/dev`, the `mail` process isn't started.
> Because `raise_delivery_errors` is off in development, mail is then silently dropped. Run
> `bin/dev` (or start `mailpit --smtp 0.0.0.0:1025 --listen 0.0.0.0:8025` yourself) to catch it.

> **Local (non-container) setup:** install Mailpit yourself — see the
> [Mailpit install docs](https://mailpit.axllent.org/docs/install/).

---

## Day-to-day commands

```bash
# Server / assets
bin/dev                      # all dev processes (web + tailwind:watch)
bin/rails server             # web only

# Database
bin/rails db:prepare         # create + migrate + seed if needed
bin/rails db:migrate
bin/rails db:seed

# Console
bin/rails console

# Background jobs (only if you need to process the queue locally)
bin/jobs                     # runs the Solid Queue worker
```

---

## Domain model

The data model is a hierarchy rooted at the **Account** (the couple's workspace):

```
User ──< AccountUser >── Account ──< Event ──┬── Guest ──> GuestCategory
       │                        │            ├── EventVenue
       │                        │            └── EventSupplier ──> SupplierCategory
       └── AccountCollaboratorInvite (pending members, emailed a token)

EventVenue / EventSupplier  (both are "Payable")
        ├──< PaymentTerm  (the schedule: e.g. "30% on booking, balance 2 weeks before")
        └──< Remittance   (money actually paid, with method + receipt)

EventVenue / EventSupplier  ──< ContactPerson ──< ContactChannel  (phone/email/socials…)
EventVenue                  ──  Address        (polymorphic, one per venue)
```

### The core records


| Model                        | What it represents                                                                                                                    |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| **User**                     | A login (Devise). Belongs to one or more accounts through `AccountUser`.                                                              |
| **Account**                  | The couple's workspace (the tenant). Owns `currency` (default `PHP`) and `time_zone` (default `Asia/Manila`).                         |
| **AccountUser**              | Membership join row with a `role` enum (`coordinator`/`bride`/`groom`) and an `owner` boolean (exactly one owner per account).        |
| **AccountCollaboratorInvite**| A pending invitation to join an account in a given role. Carries a `has_secure_token`, expires after 14 days, emailed to the invitee. |
| **Event**                    | The wedding. Has a `title`, `event_date`, `theme`. Seeds default guest **and** supplier categories on create.                        |
| **Guest**                    | A person on the list. `age_group` (`adult`/`child`), `guest_of` (`bride`/`groom`/`both`), a category.                                 |
| **GuestCategory**            | A grouping for guests (e.g. "Family", "Friends"). Event-scoped.                                                                       |
| **EventVenue**               | A venue booked for the wedding: `name`, `venue_type` (church/garden/beach/hall/hotel), `website`, a `role` (`ceremony`/`reception`), `status`, cost, and timing. |
| **SupplierCategory**         | A grouping for suppliers (e.g. "Catering", "Photography").                                                                            |
| **EventSupplier**            | A vendor engaged for the wedding: `name`, `website`, a category, `status`, and cost.                                                  |
| **ContactPerson**            | A named contact (polymorphic on `contactable`) for a venue or supplier, with a `role` and an `is_primary` flag.                       |
| **ContactChannel**           | A way to reach a `ContactPerson` — a typed value (`phone`, `mobile`, `email`, `whatsapp`, `viber`, `messenger`, `website`, …).        |
| **Address**                  | A polymorphic (`addressable`) postal address — one per venue.                                                                         |
| **PaymentTerm**              | One installment in a payment schedule (polymorphic on `payable`). Fixed or %-based, with a due date computed from an anchor + offset. |
| **Remittance**               | A payment the couple actually made (polymorphic on `payable`, optionally tied to a `PaymentTerm`), with `payment_method`, reference, payer, and an optional receipt. |


### Bookings are "Payable"

`EventVenue` and `EventSupplier` both `include Payable`
(`[app/models/concerns/payable.rb](app/models/concerns/payable.rb)`). That mixin gives them:

- `has_many :payment_terms` (ordered) and `has_many :remittances`, both polymorphic.
- Delegation of `time_zone` and `currency` down from the event/account, so any payable can be
passed to formatting helpers as `zone: record.time_zone`.
- Money roll-ups: `paid_amount` (sum of remittances), `remaining_amount`, and a
`payment_status` of `:unpaid` / `:partial` / `:paid`.

`PaymentTerm#due_date` is either an explicit date or **computed** from an `anchor`
(`booked_date` or `event_date`) plus an `offset` (value + unit + direction), so schedules
re-derive automatically when a booking date moves. Terms are fixed or percentage-based, and
carry the same `paid_amount`/`remaining_amount`/`payment_status` helpers scoped to their own
remittances.

### Contacts & addresses

Venues and suppliers carry rich contact info through two small concerns:

- **`Contactable`** (`[app/models/concerns/contactable.rb](app/models/concerns/contactable.rb)`) —
  adds `has_many :contact_persons` (ordered primary-first) with nested attributes. Each
  `ContactPerson` in turn `has_many :contact_channels` (phone, email, WhatsApp, website, …).
  `EventVenue` and `EventSupplier` are both `Contactable`.
- **`HasAddress`** (`[app/models/concerns/has_address.rb](app/models/concerns/has_address.rb)`) —
  adds a single polymorphic `has_one :address`. Named `HasAddress` (not `Addressable`) to avoid
  colliding with the `addressable` gem. `EventVenue` is `HasAddress`.

Both associations use `accepts_nested_attributes_for` with `reject_if: :all_blank`, so empty
contact/address rows in a sheet form are simply dropped.

---

## Accounts, events & sessions

There is **no path-based tenant scoping** — the active account/wedding lives in the session and
is resolved by `[AccountSessionable](app/controllers/concerns/account_sessionable.rb)`:

- `session[:account_id]` → `current_account`
- `session[:event_id]`   → `current_event` (always looked up *within* `current_account`)

`current_account` and `current_event` are exposed as `helper_method`s. Use `require_account` /
`require_event` to gate controllers.

After login, `[ApplicationController#after_sign_in_path_for](app/controllers/application_controller.rb)`
auto-selects the account/wedding when there's only one (the common case for a couple),
otherwise routes to a picker (`accounts_path` / `events_path`).

### Session lifetime

**There is no idle timeout.** Devise's `:timeoutable` is deliberately left out of the `devise`
module list on `[User](app/models/user.rb)`, and `config.timeout_in` stays commented out. Sitting
idle never signs anyone out. Don't reintroduce either.

What *does* end a session is closing the browser — and only for users who didn't opt out of it:

- **Without "Remember me":** `[config/initializers/session_store.rb](config/initializers/session_store.rb)`
  deliberately sets **no `expire_after`**, so `_wedclub_session` is a browser-session cookie. Quit
  the browser (or reboot) and the next visit needs a fresh login.
- **With "Remember me":** `config.remember_for = 30.days` and
  `config.extend_remember_period = true` in `[config/initializers/devise.rb](config/initializers/devise.rb)`
  — a sliding 30-day window, refreshed on every cookie-based sign-in, so an active user is never
  asked to log in again. `config.expire_all_remember_me_on_sign_out = true` means an explicit
  sign-out still kills the token.

`domain: ENV["COOKIE_DOMAIN"]` in the session store is `.wedclub.ph` in production (set in
`[config/deploy.yml](config/deploy.yml)`), unset in dev/test. Devise reads `:path`/`:domain`/
`:secure` for the remember-me cookie from these **global** session options, so this is what keeps
`remember_user_token` valid across the `www` → `app` hop — without it, a remember-me cookie written
at login on `www` is never sent to `app`. `SubdomainHost` additionally sets the domain per-request,
which covers `lvh.me` in local subdomain dev.

Because a remembered user arrives with an empty session, `require_account` self-heals by selecting
the user's first account (the same way `require_event` selects their first event) instead of
bouncing them to the landing page.

### Collaborators & ownership

An account can have more than one member. Membership is an `AccountUser` with a `role`
(`coordinator`/`bride`/`groom`) and an `owner` boolean — a partial unique index enforces
**exactly one owner per account**.

- **Inviting:** `[Accounts::InviteCollaborator](app/services/accounts/invite_collaborator.rb)`
  creates an `AccountCollaboratorInvite` (tokenized, 14-day expiry) and emails it via
  `[AccountCollaboratorMailer](app/mailers/account_collaborator_mailer.rb)`.
- **Accepting:** the invitee opens the tokenized `collaborations/:token` link;
  `[Accounts::AcceptCollaboratorInvite](app/services/accounts/accept_collaborator_invite.rb)`
  adds them to the account and marks the invite accepted.
- **Transferring:** `[Accounts::TransferOwnership](app/services/accounts/transfer_ownership.rb)`
  moves the `owner` flag to another existing member.

---

## Architecture & conventions

> The authoritative, detailed conventions live in `[CLAUDE.md](CLAUDE.md)`. Read it. The
> highlights:

### Phlex views (no ERB)

Views are Ruby classes under `app/components/`:

- `Components::Base < Phlex::HTML` — base for everything; `include RubyUI` + route/helper mixins.
- `Views::Base < Components::Base` — base for page views.

RubyUI components (buttons, tables, sheets, badges…) live in `app/components/ruby_ui/` and are
available everywhere.

### Sheet forms with Turbo

Create/edit forms are rendered inside a RubyUI **Sheet** on the index page — **not** on
separate `new`/`edit` routes. Controllers only implement `index`, `create`, `update`,
`destroy`. On success the controller returns `turbo_stream` actions to mutate the table row in
place; on failure it re-renders the form with `status: :unprocessable_content` so the sheet
stays open. (See the "Sheet forms with Turbo" section of `CLAUDE.md` for the must-follow
details — including always rendering `FormFieldError`.)

### Service objects

Complex controller actions are extracted into `app/services/<resource>/<verb>.rb` using a
`Result = Data.define(...)` pattern with a `success?` helper. Services receive **pre-filtered
params** from the controller and never touch `params` directly. Examples:
`[Accounts::Create](app/services/accounts/create.rb)`,
`[Accounts::InviteCollaborator](app/services/accounts/invite_collaborator.rb)`,
`[Accounts::AcceptCollaboratorInvite](app/services/accounts/accept_collaborator_invite.rb)`,
`[Accounts::TransferOwnership](app/services/accounts/transfer_ownership.rb)`,
`[EventVenues::Create](app/services/event_venues/create.rb)`,
`[EventSuppliers::Create](app/services/event_suppliers/create.rb)`,
`[Registrations::Create](app/services/registrations/create.rb)`.

### Datetime & timezone handling (important)

- All `datetime` columns are stored in **UTC**.
- `accounts.time_zone` (IANA string) is the **source of truth** for event-scoped datetimes.
`Event` delegates `time_zone`/`in_zone` to its account, and payables delegate up to the event.
- `ApplicationController` wraps every request in `Time.use_zone(current_event.time_zone)` via
`around_action :use_event_time_zone`, so `datetime-local` inputs parse in the account's zone.
- **Never `strftime` an event datetime in a view.** Use the helpers in
`[app/helpers/datetime_formatting.rb](app/helpers/datetime_formatting.rb)`
(`format_event_datetime`, `format_event_date`), always passing an explicit
`zone: record.time_zone`.
- Pure calendar values (`payment_terms.due_date`, `remittances.paid_at`) are `date` columns and
need no conversion.

See `CLAUDE.md` → "Datetime and timezone handling" for the full rationale and the form-prefill
gotcha (UTC values prefill as the wrong time if you skip `in_time_zone`).

---

## Testing

The suite is **RSpec** with FactoryBot, Faker, Shoulda Matchers, and Capybara (driven by
Cuprite for system tests). Factories live in `spec/factories/`.

```bash
bundle exec rspec                              # everything
bundle exec rspec spec/models/                 # a directory
bundle exec rspec spec/models/guest_spec.rb    # one file
bundle exec rspec spec/models/guest_spec.rb:42 # one example
```

---

## Linting & security

```bash
bin/rubocop           # Ruby lint (rails-omakase style)
bin/brakeman          # static security analysis
bin/bundler-audit     # known CVEs in gems
bin/importmap audit   # known CVEs in JS deps
```

`bin/ci` runs the full check suite the way CI does.

---

## Deployment

Deployment is **Kamal** (Docker). The full, step-by-step runbook — including SSH key setup and
disk-space tips — is in `[DEPLOY.md](DEPLOY.md)`. Config lives in `config/deploy.yml`.

Supporting runbooks live in `docs/`:
[Hetzner server setup](docs/hetzner-server-setup.md),
[AWS S3 setup](docs/aws-s3-setup.md),
[freeing disk space](docs/freeing-disk-space.md).

```bash
bin/kamal deploy
```

The `/up` endpoint (`rails/health#show`) returns 200 when the app boots cleanly — wire it into
your load balancer / uptime checks.

---

## License

Copyright (c) 2026 Austin Dulay. All rights reserved. See [LICENSE](LICENSE).
