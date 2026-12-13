defmodule Fleetms.Billing.Workers.SweepSubscriptions do
  @moduledoc """
  Periodic sweep (daily cron) that advances subscriptions through their lifecycle:
  lapsed active → past_due (+ renewal invoice), and past_due beyond grace → expired.
  The work itself lives in `Fleetms.Billing.Lifecycle`.
  """
  use Oban.Worker, queue: :billing, max_attempts: 3

  # The cron still fires on every deployment, so skip the work when the optional
  # billing module is off — there is nothing to sweep.
  @impl Oban.Worker
  def perform(_job) do
    if Fleetms.FeatureFlags.billing?() do
      Fleetms.Billing.Lifecycle.run()
    else
      :ok
    end
  end
end
