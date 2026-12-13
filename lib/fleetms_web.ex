defmodule FleetmsWeb do
  @moduledoc """
  The entrypoint for defining your web interface, such
  as controllers, components, channels, and so on.

  This can be used in your application as:

      use FleetmsWeb, :controller
      use FleetmsWeb, :html

  The definitions below will be executed for every controller,
  component, etc, so keep them short and clean, focused
  on imports, uses and aliases.

  Do NOT define functions inside the quoted expressions
  below. Instead, define additional modules and import
  those modules here.
  """

  # Web layer boundary. It may use the core app and both optional add-ons, since the
  # UI is where admin and billing screens live. It exports only what the application
  # start-up needs; everything else in the web layer stays internal to it.
  use Boundary,
    deps: [Fleetms, Fleetms.Platform, Fleetms.Billing],
    exports: [Endpoint, Telemetry]

  def static_paths,
    do:
      ~w(assets fonts fontawesome images favicon.ico robots.txt manifest.json service-worker.js offline.html)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      # Import common connection and controller functions to use in pipelines
      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  def channel do
    quote do
      use Phoenix.Channel
    end
  end

  def controller do
    quote do
      use Phoenix.Controller, formats: [:html, :json]

      use Gettext, backend: FleetmsWeb.Gettext

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  def live_view do
    quote do
      use Phoenix.LiveView

      unquote(html_helpers())
    end
  end

  def live_component do
    quote do
      use Phoenix.LiveComponent

      unquote(html_helpers())
    end
  end

  def html do
    quote do
      use Phoenix.Component

      # Import convenience functions from controllers
      import Phoenix.Controller,
        only: [get_csrf_token: 0, view_module: 1, view_template: 1]

      # Include general helpers for rendering HTML
      unquote(html_helpers())
    end
  end

  defp html_helpers do
    quote do
      # Translation
      use Gettext, backend: FleetmsWeb.Gettext

      # HTML escaping functionality
      import Phoenix.HTML
      # Core UI components
      import FleetmsWeb.CoreComponents

      # Common modules used in templates
      alias Phoenix.LiveView.JS
      alias FleetmsWeb.Layouts

      # Routes generation with the ~p sigil
      unquote(verified_routes())
    end
  end

  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: FleetmsWeb.Endpoint,
        router: FleetmsWeb.Router,
        statics: FleetmsWeb.static_paths()
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/live_view/etc.
  """
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
