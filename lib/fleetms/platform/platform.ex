defmodule Fleetms.Platform do
  @moduledoc """
  Platform domain: the optional operator layer that runs FleetMS as a managed
  service across many client organizations.

  This is where the people running the platform (super-admins) live, outside any
  single tenant. It covers provisioning new clients (`Fleetms.Platform.Provisioning`),
  cross-tenant rollup figures for the admin console (`Fleetms.Platform.Stats`), and
  the audit log of staff entering a client's organization (`Fleetms.Platform.AccessLog`).

  It is optional: an ordinary single-organization deployment never needs it. It is
  gated by the `:platform_admin` feature flag (off by default) and depends on the
  core application, never the other way around. See the core-versus-optional notes
  in the project README.
  """
  use Ash.Domain, otp_app: :fleetms

  # Optional operator add-on. `top_level?: true` lifts it out of the core `Fleetms`
  # tree so the web layer can depend on it while the core cannot. It depends on the
  # core app and nothing else; the core must never depend back on it. `exports: :all`
  # lets the web admin console reach the provisioning and stats modules and this
  # domain's code interface.
  use Boundary, top_level?: true, deps: [Fleetms], exports: :all

  resources do
    resource Fleetms.Platform.AccessLog do
      define :record_platform_access, action: :record
      define :list_platform_access_logs, action: :list
    end
  end
end
