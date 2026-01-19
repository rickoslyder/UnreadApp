defmodule Unread.Captures.UrlCanonicalizer do
  @tracking_params ~w(
    utm_source
    utm_medium
    utm_campaign
    utm_term
    utm_content
    fbclid
    gclid
  )

  def canonicalize(url) when is_binary(url) do
    with {:ok, uri} <- URI.new(url) do
      cleaned_query =
        uri.query
        |> parse_query()
        |> Enum.reject(fn {key, _} -> key in @tracking_params end)
        |> URI.encode_query()

      uri
      |> Map.put(:query, if(cleaned_query == "", do: nil, else: cleaned_query))
      |> Map.put(:fragment, nil)
      |> URI.to_string()
    else
      _ -> url
    end
  end

  defp parse_query(nil), do: []
  defp parse_query(query), do: URI.decode_query(query)
end

