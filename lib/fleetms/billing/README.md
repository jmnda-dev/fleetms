# Billing module (optional)

The **billing** module is the subscription/billing layer for running FleetMS as a
commercial service: the plans the platform offers, each organization's subscription
and entitlement, the invoices it is issued, and the payments collected against them.
It is optional and commercial — a free or self-hosted deployment never needs it.

It is gated by the **`:billing` feature flag, which is off by default**. With the
flag off, none of this runs — the in-app billing page redirects away, the dashboard
shows no billing notice, the payment-provider callbacks return 404, the nav link is
hidden, and the daily subscription sweep is a no-op. Enable it (from
`/admin/feature-flags`, or `Fleetms.FeatureFlags.enable(:billing)`) only on a
deployment that charges for the service.

## The data model

These are **platform-level** records — an organization pays the platform — so they
live in the **public schema** and are keyed by `organization_id`. They are *not*
tenant data.

| Resource | What it is |
|---|---|
| `Plan` | A subscription plan on offer. Supports a flat `price` and/or a `price_per_vehicle`; a subscription's `quantity` (vehicles) drives the per-vehicle part. Prices are `Money` values (ZMW by default). |
| `Subscription` | An organization's subscription to a plan, and the source of truth for its **entitlement**. `active_now?` is true while a paid or trial period is current. |
| `Invoice` | A bill for a subscription period (or a one-off), with its own `Money` totals and embedded line items. |
| `Payment` | A single collection attempt against an invoice, through one provider — carries the checkout URL / instructions and the raw request/response snapshots. |

### Lifecycles (AshStateMachine)

- **Subscription** `:status`: `incomplete → active → active (renew)`, with
  `past_due` (dunning) and `expired` / `canceled` off-ramps. `trialing` is entitled.
- **Invoice** `:status`: `draft → open → paid`, with `void` / `uncollectible`.
- **Payment** `:status`: `pending → processing → succeeded`, with
  `failed` / `canceled` / `expired`.

## The moving parts

| Module | Responsibility |
|---|---|
| `Fleetms.Billing.Checkout` | The guarded entry point: authorizes an org owner (or staff) to subscribe and pay, or pay an open invoice, then performs the writes as the system. |
| `Fleetms.Billing.Payments` | The provider-neutral seam: initiates the handoff, applies a confirmation (webhook or verify) to the `Payment` state machine, and cascades a success to the invoice and subscription. |
| `Fleetms.Billing.Entitlement` | Read-side helper that turns an org's latest subscription into a dunning notice (`:past_due` / `:expired` / none) for the UI. |
| `Fleetms.Billing.Lifecycle` | Time-driven transitions (active → past_due with a renewal invoice; past_due → expired). |
| `providers/` | Payment-provider adapters — `dpo.ex` (redirect) and `lenco.ex` (pay-in). |
| `workers/` | `sweep_subscriptions.ex` runs `Lifecycle` daily; `verify_payment.ex` polls a pending payment's status. |

The web side is `FleetmsWeb.BillingLive`, the dashboard billing notice, and the
`FleetmsWeb.Billing.DpoReturnController` / `LencoWebhookController` callbacks.

Billing writes are otherwise system-only (enforced by the resource policies); user
actions go through `Checkout`, and provider callbacks / the sweep run as the system.

## Boundary

This module depends on the core application and **the core never depends on it**.
That one-way rule is enforced at compile time by the
[`boundary`](https://hex.pm/packages/boundary) library: `Fleetms.Billing` is a
`top_level?: true` boundary with `deps: [Fleetms]`. (It keeps one `dirty_xrefs`
exception for the DPO adapter building its return URL from `FleetmsWeb.Endpoint`.)

## Related

- `Fleetms.FeatureFlags` — the flag definitions and defaults.
- The platform module (`lib/fleetms/platform/`) — the other optional module.
- The "Core vs optional modules" section of the top-level `README.md`.
