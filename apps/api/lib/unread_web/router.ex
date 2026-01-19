defmodule UnreadWeb.Router do
  use UnreadWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {UnreadWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug UnreadWeb.Plugs.AuthPlug
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug UnreadWeb.Plugs.ApiAuthPlug
    plug UnreadWeb.Plugs.RateLimitPlug
  end

  pipeline :api_pro do
    plug :accepts, ["json"]
    plug UnreadWeb.Plugs.ApiAuthPlug
    plug UnreadWeb.Plugs.RateLimitPlug
    plug UnreadWeb.Plugs.PlanGatePlug, required_feature: :digest_access
  end

  pipeline :api_public do
    plug :accepts, ["json"]
  end

  pipeline :require_auth do
    plug UnreadWeb.Plugs.RequireAuthPlug
  end

  scope "/", UnreadWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/login", AuthController, :login
    get "/signup", AuthController, :signup
    post "/session", AuthController, :create_session
    delete "/session", AuthController, :delete_session
    get "/auth/google", AuthController, :google_request
    get "/auth/google/callback", AuthController, :google_callback
  end

  scope "/app", UnreadWeb do
    pipe_through [:browser, :require_auth]

    live "/", DashboardLive
    live "/captures", CapturesLive
    live "/digests", DigestsLive
    live "/digests/:id", DigestShowLive
    live "/settings", SettingsLive
    live "/onboarding", OnboardingLive

    post "/billing/checkout", BillingController, :checkout
    post "/billing/portal", BillingController, :portal
  end

  scope "/api/v1", UnreadWeb.API, as: :api do
    pipe_through :api_public

    post "/auth/login", AuthController, :login
  end

  scope "/api/v1", UnreadWeb.API, as: :api do
    pipe_through :api

    post "/captures", CaptureController, :create
    get "/captures", CaptureController, :index
    get "/captures/:id", CaptureController, :show
    post "/captures/:id/archive", CaptureController, :archive
    delete "/captures/:id", CaptureController, :delete
  end

  scope "/api/v1", UnreadWeb.API, as: :api do
    pipe_through :api_pro

    get "/digests/today", DigestController, :today
    get "/digests", DigestController, :index
  end

  scope "/t", UnreadWeb do
    get "/o/:token", TrackingController, :open
    get "/c/:token", TrackingController, :click
  end

  scope "/webhooks", UnreadWeb do
    pipe_through :api_public
    post "/stripe", WebhookController, :stripe
  end
end

