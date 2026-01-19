defmodule UnreadWeb.ErrorJSON do
  def render(_template, assigns) do
    %{errors: %{detail: assigns[:reason] || "Not found"}}
  end
end

