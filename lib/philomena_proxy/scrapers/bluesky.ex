defmodule PhilomenaProxy.Scrapers.Bluesky do
  @moduledoc false

  alias PhilomenaProxy.Scrapers.Scraper
  alias PhilomenaProxy.Scrapers

  @behaviour Scraper

  @url_regex ~r|https://bsky\.app/profile/([^/]+)/post/([^/?#]+)|
  @fullsize_image_regex ~r|.*/img/feed_fullsize/plain/([^/]+)/([^@]+).*|
  @blob_image_url_pattern "https://bsky.social/xrpc/com.atproto.sync.getBlob/?did=\\1&cid=\\2"

  @spec can_handle?(URI.t(), String.t()) :: boolean()
  def can_handle?(_uri, url) do
    String.match?(url, @url_regex)
  end

  @spec scrape(URI.t(), Scrapers.url()) :: Scrapers.scrape_result()
  def scrape(_uri, url) do
    [handle, cid] = Regex.run(@url_regex, url, capture: :all_but_first)

    with {:ok, did} <- fetch_did(handle),
         {:ok, response} <- get_post(did, cid),
         {:ok, [post]} <- Map.fetch(response, "posts") do
      images = get_in(post["embed"]["images"]) || get_in(post["embed"]["media"]["images"]) || []
      text = get_in(post["record"]["text"])

      %{
        source_url: url,
        author_name: domain_first_component(post["author"]["handle"]),
        description: text,
        images:
          Enum.map(
            images,
            &%{
              url: String.replace(&1["fullsize"], @fullsize_image_regex, @blob_image_url_pattern),
              camo_url: PhilomenaProxy.Camo.image_url(&1["thumb"])
            }
          )
      }
    else
      _ ->
        nil
    end
  end

  defp domain_first_component(domain) do
    case String.split(domain, ".", parts: 2) do
      [name | _] ->
        name

      _ ->
        domain
    end
  end

  defp fetch_did(<<"did:", _rest::binary>> = handle) do
    {:ok, handle}
  end

  defp fetch_did(handle) do
    with {:ok, response} <- resolve_handle(handle),
         {:ok, handle} <- Map.fetch(response, "did") do
      {:ok, handle}
    else
      _ ->
        :error
    end
  end

  defp resolve_handle(handle) do
    bsky_xrpc_call("com.atproto.identity.resolveHandle", %{"handle" => handle})
  end

  defp get_post(did, cid) do
    bsky_xrpc_call(
      "app.bsky.feed.getPosts",
      %{"uris" => "at://#{did}/app.bsky.feed.post/#{cid}"}
    )
  end

  @spec bsky_xrpc_call(method :: String.t(), params :: %{String.t() => String.t()}) ::
          {:ok, map()} | :error
  defp bsky_xrpc_call(method, params) do
    query = URI.encode_query(params)

    uri =
      "https://public.api.bsky.app/xrpc"
      |> URI.parse()
      |> URI.append_path("/#{method}")
      |> URI.append_query(query)
      |> URI.to_string()

    with {:ok, %{body: body, status: 200}} <- PhilomenaProxy.Http.get(uri),
         {:ok, response} <- JSON.decode(body) do
      {:ok, response}
    else
      _ ->
        :error
    end
  end
end
