defmodule Unread.Mailer do
  alias Unread.Mailer.ResendClient

  def send_email(%{to: to, subject: subject, html: html}) do
    ResendClient.send_email(%{
      from: from_email(),
      to: to,
      subject: subject,
      html: html
    })
  end

  def from_email do
    Application.get_env(:unread, __MODULE__)[:from_email] || "digest@tryunread.com"
  end
end

