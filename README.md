<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="priv/static/images/logo_dark.svg">
    <img src="priv/static/images/logo_light.svg" alt="FleetMS" height="56">
  </picture>
</p>

<h1 align="center">FleetMS</h1>

<p align="center">
  <strong>An open-source fleet maintenance &amp; management app, built with Elixir, Phoenix and the <a href="https://ash-hq.org">Ash Framework</a>.</strong>
</p>

<p align="center">
  <img alt="Elixir" src="https://img.shields.io/badge/Elixir-1.15%2B-4B275F?logo=elixir&logoColor=white">
  <img alt="Phoenix" src="https://img.shields.io/badge/Phoenix-1.8-FD4F00?logo=phoenixframework&logoColor=white">
  <img alt="Ash Framework" src="https://img.shields.io/badge/Ash-3.x-584455">
  <img alt="PostgreSQL" src="https://img.shields.io/badge/PostgreSQL-13%2B-4169E1?logo=postgresql&logoColor=white">
</p>

---

FleetMS helps a business keep track of its vehicles and everything that keeps them
on the road: services and repairs, inspections, fuel, spare parts, driver
assignments, licence and insurance renewals, and the costs behind all of it. It is
a full web app, with a companion mobile app for drivers and field staff.

<p align="center">
  <img src="docs/screenshots/dashboard.png" alt="FleetMS dashboard" width="900">
</p>

## Features

**Vehicles**
- A central register of every vehicle, with make/model, status, mileage, photos and notes.
- **Bulk import from a CSV** so you can onboard an existing fleet in minutes.
- Driver assignments and a history of who drove what.
- Renewal tracking for licences, insurance, road tax and fitness certificates — with reminders.

**Maintenance**
- Work orders for repairs and scheduled services, with labour, parts and costs.
- Service tasks and service groups to standardise the jobs you do often.
- Service reminders based on time or mileage.

**Inspections**
- Build your own inspection forms (a drag-and-drop form builder).
- Drivers fill them in on the web or the mobile app.
- Schedule recurring inspections and assign them to drivers or vehicles.

**Issues**
- Report faults against a vehicle, discuss them in comments (with @mentions), and
  turn them into work orders.

**Inventory**
- Track spare parts, stock levels across locations, and get low-stock warnings.

**Fuel &amp; expenses**
- Log fuel-ups and other costs, and see spend per vehicle over time.

**Reports &amp; dashboard**
- A dashboard with fleet status, spend, open issues and what's coming due.
- Reports for maintenance, cost of ownership, fuel, and the driver roster.

**Running the organisation**
- Multiple organisations on one install, each with its own isolated data.
- Roles and permissions, team invitations, and per-user notification preferences.
- Your own units, currency, timezone and date format.
- A JSON API (with API keys) for integrations, and an admin console for staff.

## Screenshots

| | |
|---|---|
| **Vehicles** | **Work orders** |
| ![Vehicles](docs/screenshots/vehicles.png) | ![Work orders](docs/screenshots/work-orders.png) |
| **Maintenance report** | **Inspections** |
| ![Maintenance report](docs/screenshots/report-maintenance.png) | ![Inspections](docs/screenshots/inspections.png) |
| **Issues** | **Bulk vehicle import** |
| ![Issues](docs/screenshots/issues.png) | ![Import](docs/screenshots/vehicle-import.png) |

## How it uses Ash

Almost all of the application's behaviour lives in **Ash resources** — the data
model, the business rules, who can do what, and how it is all exposed. The Ash
features this project uses:

| What you'll see | How it's done |
|---|---|
| **Multitenancy** — each organisation's data fully isolated | Schema-per-tenant with `AshPostgres`, scoped by the URL (`/o/:org_id`) |
| **Authorization** — roles and fine-grained permissions | `Ash.Policy.Authorizer` policies on every resource |
| **Authentication** — password login, invitations, API keys | `AshAuthentication` + `AshAuthentication.Phoenix` |
| **Background jobs** — reminders, recurring inspections | `AshOban` on top of Oban |
| **Audit trail** — history of changes with a timeline | `AshPaperTrail` |
| **Money** — costs and spend in the org's own currency | `AshMoney` / `ex_money` |
| **Public API** — a JSON:API for integrations | `AshJsonApi` |
| **Admin console** — staff tooling for free | `AshAdmin` |

Because the rules live in the resources, the Phoenix LiveViews stay thin: they call
**code interfaces** on the domains and render the result. If you want to understand
the app, start in `lib/fleetms/` (the domains and resources), not the web layer.

## Tech stack

- **Elixir** &amp; **Phoenix** (LiveView) for the web app
- **Ash Framework 3.x** for the domain model and business logic
- **PostgreSQL** as the database (schema-per-tenant multitenancy)
- **Tailwind CSS** + Flowbite for the UI, with a few **Svelte** islands for richer
  widgets (charts, the inspection form builder)
- **Oban** for background jobs
- **Flutter** for the [mobile app](mobile/) (offline-first, talks to the JSON API)

## How it's organized

### The accounts model (and why it looks the way it does)

The one idea worth understanding before reading the code is **who the tenants are**.

- **Organization = tenant.** Every organization gets its **own PostgreSQL schema**,
  so one company's data is physically isolated from another's. You're always working
  "inside" an org, reached by the URL `/o/:org_id`. A normal business signs up, owns
  its org, and invites members who get roles and permissions.

- **Two kinds of client, because real customers come in two shapes.** The project is
  built to be run as a managed service, where staff onboard clients for them. A
  **business client** is just a normal organization (its own schema), provisioned by
  staff. But giving a *solo* owner-operator a whole dedicated schema is wasteful and
  heavy — so an **individual client** instead joins one shared, hidden
  **"individuals pool"** organization. Everyone in the pool lives in a single schema
  and is kept apart not by a wall of schemas but by **authorization**: each record
  carries an `owner_id`, and a policy filters every read to the current person's own
  rows. Same app, two containers — a separate schema when it's worth it, a shared
  pool when it isn't. (The individuals pool is gated by a feature flag; with it off,
  FleetMS is a plain schema-per-org app.)

- **Platform admin = the staff view across all tenants.** Because someone has to run
  the managed service, a user flagged `is_super_admin` is **platform staff**. They
  get a separate, tenant-less console at **`/admin`** — a rollup across every org,
  the client list, the individuals pool, provisioning (KYC), the access log and
  feature flags. It's deliberately outside any single org, because its whole job is
  to sit *above* them. Staff signing in first land on the workspace picker; the
  "Platform Admin" shortcut there (and in the in-app menu) takes them into the console.

If that model makes sense, the rest of the code reads easily. The deeper rationale
lives in the module docs — start with `Fleetms.Individuals`, `Fleetms.Provisioning`
and `FleetmsWeb.AdminLive.Dashboard`.

### Core vs optional modules

The fleet-management app is the core, and it stands on its own. Two things that only
matter when FleetMS is run as a **commercial managed service** are packaged as
**optional modules**, each behind a feature flag that is **off by default**:

| Module | Flag | What it adds | Lives in |
|---|---|---|---|
| **Platform admin** | `:platform_admin` | The cross-organization staff console at `/admin` — a rollup across every org, the client list, the individuals pool, provisioning (KYC) and the access log — plus the cross-org staff-access session that powers it. | `lib/fleetms/platform/` |
| **Billing** | `:billing` | Subscription plans, subscriptions and their entitlement, invoices, payments and the payment-provider integrations (DPO, Lenco), the in-app billing page, and the daily subscription sweep. | `lib/fleetms/billing/` |

With both flags off (the default), the app is a plain multi-organization fleet
manager: no `/admin` console, no billing page, no payment callbacks, no super-admin
powers, and the related navigation is hidden. Nothing in these modules runs. Turn a
flag on — from `/admin/feature-flags` or `Fleetms.FeatureFlags.enable/1` — on a
deployment that actually runs the platform or charges for the service.

The dependency only ever points one way: the optional modules depend on the core,
and the core never depends on them. That one-way rule is enforced at compile time by
the [`boundary`](https://hex.pm/packages/boundary) library, so the fleet app can be
read, run and reasoned about without the operator layer. Each module's folder has a
`README.md` with the details.

### Code layout

```
lib/
  fleetms/            # The heart of the app: Ash domains & resources (business logic)
    accounts/         #   organizations, users, roles, invitations, API keys
    vehicle_management/#  vehicles, renewals, assignments
    maintenance/      #   work orders, service tasks & reminders
    inspections/      #   inspection forms, assignments, workflows
    inventory/        #   parts & stock
    vehicle_issues/   #   fault reports
    fuel_management/ expenses/ drivers/ contacts/ …   # the rest of the domains
    individuals/      #   the shared "individuals pool" logic
    billing/          #   subscriptions & payment providers
    emails.ex  dashboard.ex  provisioning.ex  scope.ex  …   # supporting modules
  fleetms_web/        # The thin web layer (Phoenix)
    live/             #   LiveViews — one folder per feature (+ admin_live/, org_live/)
    components/       #   layouts & shared UI components
    controllers/      #   a few plain controllers (auth, JSON:API edges, uploads)
    plugs/            #   request pipeline (tenant resolution, super-admin gate, …)
assets/               # JS/CSS, Tailwind config, Svelte islands (charts, form builder)
priv/repo/            # migrations (public schema) + tenant_migrations (per-org schema)
config/               # app configuration (config, dev, prod, runtime, test)
test/                 # mirrors lib/ — resource tests + LiveView tests
docs/                 # the user & admin manual, and the README screenshots
mobile/               # the Flutter app
bruno/                # a Bruno collection for exercising the JSON API
```

Each domain context now lives inside its own folder with the context module next to
its resources (e.g. `lib/fleetms/accounts/accounts.ex`), so everything for a context
is in one place.

## Running it locally

**You will need:** Elixir ~> 1.15, Erlang/OTP, PostgreSQL 13+, and
[pnpm](https://pnpm.io/) for front-end assets.

```bash
# 1. Get the code
git clone https://github.com/jmnda-dev/fleetms.git
cd fleetms

# 2. Install dependencies, create and seed the database
mix setup

# 3. Start the server
mix phx.server
```

Then open <http://localhost:4000>.

The seed data creates a demo organisation ("Kabwe Haulage Ltd") you can sign in to:

| Email | Password |
|---|---|
| `manager@kabwehaulage.example` | `password1234` |

> The seeds are sample data for exploring the app — not real credentials.

## The mobile app

There is a Flutter app under [`mobile/`](mobile/) aimed at drivers and field staff:
sign in, see your vehicles, log fuel, run inspections and report issues — all
offline-first, syncing to the server through the JSON API when back online. See its
[README](mobile/README.md) to run it.

## Documentation

A task-oriented user manual lives in [`docs/manual/`](docs/manual/) — organised by
who you are (admin, driver) and what you're trying to get done.

## Project status

FleetMS is under active development. The core web app is feature-complete across the
modules above; the mobile app covers the driver/field-worker flows. Known areas
still in progress include manager-side mobile screens, single sign-on, and SMS
notifications. It has not yet been used by a real fleet in production.

## License

Released under the [MIT License](LICENSE) — you are free to use, copy, modify, and
distribute it, including commercially. It is provided "as is", with no warranty.

---

<p align="center"><em>Built with Elixir, Phoenix and Ash. 🚚</em></p>
