defmodule PhilomenaWeb.Image.ComparisonController do
  use PhilomenaWeb, :controller

  alias Philomena.Images

  action_fallback PhilomenaWeb.FallbackController

  def show(conn, %{"image_id" => source_id, "id" => target_id}) do
    with {:ok, {source, target}} <-
           Images.show_image_comparison(conn.assigns.actor, source_id, target_id) do
      render(conn, "show.html",
        title: "Comparing images ##{source_id} and ##{target_id}",
        source: source,
        target: target,
        layout_class: "layout--wide"
      )
    end
  end
end
