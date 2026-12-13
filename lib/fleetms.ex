defmodule Fleetms do
  @moduledoc """
  Fleetms keeps the contexts that define your domain
  and business logic.

  Contexts are also responsible for managing your data, regardless
  if it comes from the database, an external API or others.
  """

  # Core application boundary. It must not depend on the optional operator add-ons
  # (`Fleetms.Platform`, `Fleetms.Billing`), which is why neither appears in `deps`.
  # Those add-ons depend on the core, never the other way around; the boundary
  # compiler enforces that one-way rule.
  #
  # `exports: :all` makes the whole context layer available to the add-ons and the
  # web layer, the way an app's schemas and contexts normally are.
  #
  # `dirty_xrefs` tolerates a few pre-existing core-to-web references (the metrics
  # setup in `Fleetms.PromEx` and the e-mail senders that build URLs with the
  # endpoint). These are left as-is here so this change stays focused on the
  # optional-module boundary; untangling them can come later.
  use Boundary,
    deps: [],
    exports: :all,
    dirty_xrefs: [FleetmsWeb, FleetmsWeb.Endpoint, FleetmsWeb.Router]
end
