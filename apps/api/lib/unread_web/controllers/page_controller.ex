defmodule UnreadWeb.PageController do
  use UnreadWeb, :controller

  def home(conn, _params) do
    html(conn, """
    <html>
      <body style="background:#0b0b0b;color:#fff;font-family:system-ui;padding:40px;">
        <h1>You don't read. We do.</h1>
        <p>Save articles. We'll summarize them overnight. Wake up informed.</p>
        <a href="/signup" style="color:#6366F1;">Start your 14-day trial →</a>
      </body>
    </html>
    """)
  end
end

