defmodule Unread.Mailer.EmailRenderer do
  @moduledoc """
  Renders HTML emails via the @unread/emails React Email package.

  We do this in a small Node process to keep Phoenix mail composition simple.
  """

  @emails_dir Path.expand("../../../../packages/emails", __DIR__)

  def render_digest!(payload) when is_map(payload) do
    node = System.find_executable("node") || raise "node not found on PATH"

    # We rely on the emails package being built (dist/ exists).
    script = Path.join(@emails_dir, "render-digest.mjs")

    json = Jason.encode!(payload)

    {out, status} =
      System.cmd(node, [script],
        cd: @emails_dir,
        env: [{"NODE_ENV", "production"}],
        input: json,
        stderr_to_stdout: true
      )

    if status != 0 do
      raise "email render failed (status=#{status}):\n#{out}"
    end

    out
  end
end
