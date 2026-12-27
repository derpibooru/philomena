defmodule Philomena.ThumbnailWorker do
  alias Philomena.Events
  alias Philomena.Images.Thumbnailer
  alias Philomena.Images

  def perform(image_id) do
    Thumbnailer.generate_thumbnails(image_id)

    image = Images.load_image_for_reindex!(image_id)

    if image.approved do
      Events.broadcast(%Events.ImageProcess{image_id: image_id})
    end

    Images.reindex_image(image)
  end
end
