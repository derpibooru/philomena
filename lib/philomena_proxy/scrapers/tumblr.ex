defmodule PhilomenaProxy.Scrapers.Tumblr do
  @moduledoc false

  alias PhilomenaProxy.Scrapers.Scraper
  alias PhilomenaProxy.Scrapers

  @behaviour Scraper

  @old_url_regex ~r|\Ahttps?://(?:.*)/(?:image\|post)/(\d+)(?:\z\|[/?#])|
  @new_url_regex ~r|\Ahttps?://(?:www\.)?tumblr\.com/([^\\]*)/(\d+)(?:\z\|[/?#])|
  # Captures the path segments shared by every size of one image, then the width.
  @media_regex ~r|https?://(?:\d+\.)?media\.tumblr\.com/([a-f\d]+/[a-f\d]+-[a-f\d]+)/s(\d+)x\d+/[a-f\d]+\.(?:png\|jpe?g\|gif)|i
  @size_regex ~r|_(\d+)(\..+)\z|
  @sizes [1280, 540, 500, 400, 250, 100, 75]

  # DNS A record ranges used for Tumblr custom-hosted blogs
  @tumblr_ranges [
    # 66.6.32.0/24..66.6.33.0/24
    {{66, 6, 32, 0}, {66, 6, 33, 255}},
    # 66.6.44.0/24
    {{66, 6, 44, 0}, {66, 6, 44, 255}},
    # 74.114.152.0/24..74.114.155.0/24
    {{74, 114, 152, 0}, {74, 114, 155, 255}}
  ]

  @spec can_handle?(URI.t(), String.t()) :: true | false
  def can_handle?(uri, url) do
    String.match?(url, @new_url_regex) or
      (String.match?(url, @old_url_regex) and tumblr_domain?(uri.host))
  end

  @spec scrape(URI.t(), Scrapers.url()) :: Scrapers.scrape_result() | nil
  def scrape(uri, url) do
    {blog, post_id} = get_blog_and_post_id(uri, url)

    api_url =
      "https://api.tumblr.com/v2/blog/#{blog}/posts/photo?id=#{post_id}&api_key=#{tumblr_api_key()}"

    with {:ok, %{body: body, status: 200}} <- PhilomenaProxy.Http.get(api_url),
         {:ok, response} <- JSON.decode(body),
         %{"response" => %{"posts" => [post | _rest]}} <- response do
      process_post(post)
    else
      _ ->
        nil
    end
  end

  defp process_post(%{"type" => "photo"} = post) do
    images =
      post["photos"]
      |> Enum.map(fn photo ->
        image = upsize(photo["original_size"]["url"])

        %{"url" => preview} =
          Enum.find(photo["alt_sizes"], &(&1["width"] == 400)) || %{"url" => image}

        %{url: image, camo_url: PhilomenaProxy.Camo.image_url(preview)}
      end)

    add_meta(post, images)
  end

  defp process_post(%{"type" => "text"} = post),
    do: add_meta(post, inline_images(post["body"]))

  defp process_post(%{"type" => "answer"} = post),
    do: add_meta(post, inline_images(post["answer"]))

  defp process_post(_post), do: nil

  # Inline images appear once per srcset size; keep the widest of each,
  # in order of first appearance.
  defp inline_images(html) when is_binary(html) do
    matches = Regex.scan(@media_regex, html)

    widest =
      Enum.reduce(matches, %{}, fn [url, image, width], acc ->
        candidate = {String.to_integer(width), url}
        Map.update(acc, image, candidate, &max(&1, candidate))
      end)

    matches
    |> Enum.map(fn [_url, image, _width] -> image end)
    |> Enum.uniq()
    |> Enum.map(fn image ->
      {_width, url} = widest[image]
      %{url: url, camo_url: PhilomenaProxy.Camo.image_url(url)}
    end)
  end

  defp inline_images(_html), do: []

  defp upsize(image_url) do
    @sizes
    |> Enum.map(&String.replace(image_url, @size_regex, "_#{&1}\\2"))
    |> Enum.find(&url_ok?/1)
  end

  defp url_ok?(url) do
    match?({:ok, %{status: 200}}, PhilomenaProxy.Http.head(url))
  end

  defp add_meta(post, images) do
    source = post["post_url"]
    author = post["blog_name"]
    description = post["summary"]

    %{
      source_url: source,
      author_name: author,
      description: description,
      images: images
    }
  end

  def tumblr_domain?(host) do
    host
    |> String.to_charlist()
    |> :inet_res.lookup(:in, :a)
    |> case do
      [address | _rest] ->
        Enum.any?(@tumblr_ranges, fn {first, last} ->
          tuple_size(address) == tuple_size(first) and address >= first and address <= last
        end)

      _ ->
        false
    end
  end

  defp get_blog_and_post_id(%URI{} = uri, url) do
    case Regex.run(@new_url_regex, url, capture: :all_but_first) do
      [blog, post_id] ->
        {blog, post_id}

      _ ->
        [post_id] = Regex.run(@old_url_regex, url, capture: :all_but_first)
        {uri.host, post_id}
    end
  end

  defp tumblr_api_key do
    Application.get_env(:philomena, :tumblr_api_key)
  end
end
