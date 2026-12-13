# Platform module (optional)

The **platform** module is the operator layer for running FleetMS as a managed
service across many client organizations. It is optional: an ordinary
single-organization or self-hosted deployment never needs it.

It is gated by the **`:platform_admin` feature flag, which is off by default**.
With the flag off, none of this runs — the `/admin` console and its routes are
unreachable, the navigation links are hidden, and a super-admin gets no cross-org
staff powers. Enable it (from `/admin/feature-flags`, or
`Fleetms.FeatureFlags.enable(:platform_admin)`) only on a deployment that actually
runs the platform.

## What it covers

Platform staff (users flagged `is_super_admin`) work *outside* any single tenant,
in a separate console at `/admin` that rolls up across every organization.

| Module | Responsibility |
|---|---|
| `Fleetms.Platform.Provisioning` | Onboarding new clients — business clients get their own organization/schema; individual clients join the shared "individuals pool". Covers the KYC/approval step. |
| `Fleetms.Platform.Stats` | Cross-tenant rollup figures for the admin dashboard (counts and totals across all orgs). |
| `Fleetms.Platform.AccessLog` | An audit log recording whenever a staff member enters a client's organization. |

The web side lives under `lib/fleetms_web/live/admin_live/` and the
`FleetmsWeb.AdminController` entry/leave routes.

## Boundary

This module depends on the core application and **the core never depends on it**.
That one-way rule is enforced at compile time by the
[`boundary`](https://hex.pm/packages/boundary) library: `Fleetms.Platform` is a
`top_level?: true` boundary with `deps: [Fleetms]`. So the fleet app compiles, runs
and reads on its own, and this module can be removed or left dormant without
touching the core.

## Related

- `Fleetms.FeatureFlags` — the flag definitions and defaults.
- The billing module (`lib/fleetms/billing/`) — the other optional, commercial module.
- The "Core vs optional modules" section of the top-level `README.md`.
