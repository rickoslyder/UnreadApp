defmodule Unread.Billing.StripeClient do
  alias Unread.Accounts.User

  def create_checkout_session(%User{} = user, price_id) do
    Stripe.Checkout.Session.create(%{
      mode: "subscription",
      customer_email: user.email,
      customer: user.stripe_customer_id,
      line_items: [%{price: price_id, quantity: 1}],
      success_url: "#{base_url()}/app?checkout=success",
      cancel_url: "#{base_url()}/app/settings?checkout=cancelled",
      subscription_data: %{metadata: %{user_id: user.id}}
    })
  end

  def create_portal_session(%User{} = user) do
    Stripe.BillingPortal.Session.create(%{
      customer: user.stripe_customer_id,
      return_url: "#{base_url()}/app/settings"
    })
  end

  def construct_event(payload, signature, secret) do
    Stripe.Webhook.construct_event(payload, signature, secret)
  end

  defp base_url do
    Application.get_env(:unread, UnreadWeb.Endpoint)[:url][:host]
    |> case do
      nil -> "https://app.tryunread.com"
      host -> "https://#{host}"
    end
  end
end

