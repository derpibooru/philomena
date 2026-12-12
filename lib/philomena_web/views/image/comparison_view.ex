defmodule PhilomenaWeb.Image.ComparisonView do
  use PhilomenaWeb, :view

  alias Philomena.DuplicateReports.Comparison
  alias PhilomenaWeb.ImageView

  def comparison_url(conn, image),
    do: ImageView.thumb_url(image, can?(conn, :show, image), :full)

  defdelegate largest_dimensions(images), to: Comparison
end
