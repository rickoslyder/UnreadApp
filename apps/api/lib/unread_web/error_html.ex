defmodule UnreadWeb.ErrorHTML do
  use UnreadWeb, :view

  def render("404.html", _assigns), do: "Not found"
  def render("500.html", _assigns), do: "Internal server error"
  def render(_template, _assigns), do: "Something went wrong"
end

