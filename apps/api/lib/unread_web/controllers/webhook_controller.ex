defmodule UnreadWeb.WebhookController do
  use UnreadWeb, :controller

  alias Unread.Billing
  alias Unread.Billing.StripeClient

  def stripe(conn, _params) do
    payload = conn.assigns[:raw_body] || ""
    signature = get_req_header(conn, "stripe-signature") |> List.first()
    secret = Application.fetch_env!(:unread, Unread.Billing.Stripe)[:webhook_secret]

    case StripeClient.construct_event(payload, signature, secret) do
      {:ok, %{type: "checkout.session.completed"} = event} ->
        session = event.data.object
        Billing.handle_checkout_completed(%{
          "customer_id" => session.customer,
          "subscription_id" => session.subscription,
          "user_id" => session.metadata.user_id
        })

        json(conn, %{received: true})

      {:ok, %{type: "customer.subscription.updated"} = event} ->
        sub = event.data.object

        Billing.handle_subscription_updated(%{
          "subscription_id" => sub.id,
          "status" => sub.status,
          "current_period_start" => sub.current_period_start,
          "current_period_end" => sub.current_period_end,
          "cancel_at_period_end" => sub.cancel_at_period_end
        })

        json(conn, %{received: true})

      {:ok, %{type: "customer.subscription.deleted"} = event} ->
        sub = event.data.object
        Billing.handle_subscription_deleted(%{"subscription_id" => sub.id})
        json(conn, %{received: true})

      {:ok, %{type: "invoice.payment_failed"} = event} ->
        invoice = event.data.object
        Billing.handle_payment_failed(%{"customer_id" => invoice.customer})
        json(conn, %{received: true})

      {:ok, _event} ->
        json(conn, %{received: true})

      {:error, _reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "invalid_signature"})
    end
  end
end

