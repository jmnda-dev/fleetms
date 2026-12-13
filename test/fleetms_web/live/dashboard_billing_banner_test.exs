defmodule FleetmsWeb.DashboardBillingBannerTest do
  use FleetmsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias Fleetms.Billing

  setup %{conn: conn} do
    # The billing module is off by default; the dashboard notice needs it on.
    Fleetms.FeatureFlags.enable(:billing)
    {owner, org} = user_with_org_fixture()
    %{conn: log_in_user(conn, owner), org: org}
  end

  defp past_due_subscription(org) do
    plan =
      Billing.create_plan!(
        %{
          code: "p-#{System.unique_integer([:positive])}",
          name: "Fleet",
          price: Money.new(:ZMW, 500)
        },
        authorize?: false
      )

    Billing.subscribe!(%{organization_id: org.id, plan_id: plan.id}, authorize?: false)
    |> Billing.activate_subscription!(authorize?: false)
    |> Billing.mark_subscription_past_due!(authorize?: false)
  end

  test "no banner when the subscription is healthy / absent", %{conn: conn, org: org} do
    {:ok, view, _html} = live(conn, ~p"/o/#{org}")
    # Wait for the dashboard's async load so we're testing the resolved page.
    html = render_async(view)
    refute html =~ "payment is due"
    refute html =~ "subscription has expired"
  end

  test "shows a dunning banner to the owner when past due", %{conn: conn, org: org} do
    past_due_subscription(org)

    {:ok, view, _html} = live(conn, ~p"/o/#{org}")
    html = render_async(view)

    assert html =~ "A payment is due" or html =~ "payment is due"
    assert html =~ "Go to billing"
  end
end
