defmodule PhilomenaProxy.Scrapers.Twitter do
  @moduledoc false

  alias PhilomenaProxy.Scrapers.Scraper
  alias PhilomenaProxy.Scrapers

  @behaviour Scraper

  @url_regex ~r|\Ahttps?://(?:mobile\.)?(?:twitter\|x).com/([A-Za-z\d_]+)/status/([\d]+)/?|

  @spec can_handle?(URI.t(), String.t()) :: boolean()
  def can_handle?(_uri, url) do
    String.match?(url, @url_regex)
  end

  @spec scrape(URI.t(), Scrapers.url()) :: Scrapers.scrape_result()
  def scrape(_uri, url) do
    [user, status_id] = Regex.run(@url_regex, url, capture: :all_but_first)

    api_url = "https://api.fxtwitter.com/#{user}/status/#{status_id}"

    with {:ok, %{status: 200, body: body}} <- PhilomenaProxy.Http.get(api_url),
         {:ok, response} <- JSON.decode(body),
         {:ok, tweet} <- Map.fetch(response, "tweet") do
      images = get_in(tweet["media"]["photos"]) || []
      author_name = get_in(tweet["author"]["screen_name"])

      images =
        Enum.map(images, fn image ->
          %{
            url: image["url"],
            camo_url: PhilomenaProxy.Camo.image_url(image["url"])
          }
        end)

      %{
        source_url: tweet["url"],
        author_name: author_name,
        description: tweet["text"],
        images: images
      }
    else
      _ ->
        nil
    end
  end
end
