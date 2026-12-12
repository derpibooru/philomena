defmodule PhilomenaWeb.Image.Comment.AnonymousController do
  use PhilomenaWeb, :controller

  alias Philomena.Comments

  action_fallback PhilomenaWeb.FallbackController

  def update(conn, %{"comment" => comment_params} = params) do
    case Comments.update_comment_anonymous(
           conn.assigns.actor,
           params["image_id"],
           params["comment_id"],
           comment_params
         ) do
      {:ok, comment} ->
        conn
        |> put_flash(:info, "Comment anonymity updated.")
        |> redirect(to: ~p"/images/#{comment.image_id}" <> "#comment_#{comment.id}")

      {:error, %Ecto.Changeset{}} ->
        conn
        |> put_flash(:error, "Invalid anonymity setting.")
        |> redirect(to: ~p"/")

      error ->
        error
    end
  end
end
