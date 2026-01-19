defmodule UnreadWeb.Plugs.RateLimitPlug do
  import Plug.Conn
  import Phoenix.Controller

  @burst_limit 50
  @daily_limit 200

  def init(opts), do: opts

  def call(conn, _opts) do
    case conn.assigns[:current_user] do
      nil ->
        conn

      user ->
        case check_rate_limit(user) do
          {:allow, _count} ->
            conn

          {:deny, :burst} ->
            conn
            |> put_resp_header("x-ratelimit-queued", "true")
            |> assign(:rate_limited, :queued)

          {:deny, :daily} ->
            conn
            |> put_status(429)
            |> put_resp_header("retry-after", "3600")
            |> json(%{
              error: "Daily limit reached",
              message: "You've saved a lot today! Items will process overnight."
            })
            |> halt()
        end
    end
  end

  defp check_rate_limit(user) do
    plan_multiplier = get_plan_multiplier(user.plan)
    burst_key = "capture:burst:#{user.id}"
    daily_key = "capture:daily:#{user.id}"

    case Hammer.check_rate(burst_key, :timer.hours(1), @burst_limit * plan_multiplier) do
      {:allow, _} ->
        case Hammer.check_rate(daily_key, :timer.hours(24), @daily_limit * plan_multiplier) do
          {:allow, _} -> {:allow, :ok}
          {:deny, _} -> {:deny, :daily}
        end

      {:deny, _} ->
        {:deny, :burst}
    end
  end

  defp get_plan_multiplier("pro"), do: 2
  defp get_plan_multiplier("team"), do: 3
  defp get_plan_multiplier(_), do: 1
end

