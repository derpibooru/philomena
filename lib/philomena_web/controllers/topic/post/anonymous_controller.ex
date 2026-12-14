defmodule PhilomenaWeb.Topic.Post.AnonymousController do
  use PhilomenaWeb, :controller

  alias Philomena.Posts

  action_fallback PhilomenaWeb.FallbackController

  def update(conn, %{"post" => post_params} = params) do
    case Posts.update_post_anonymous(
           conn.assigns.actor,
           params["forum_id"],
           params["topic_id"],
           params["post_id"],
           post_params
         ) do
      {:ok, post} ->
        conn
        |> put_flash(:info, "Post anonymity updated.")
        |> redirect(
          to:
            ~p"/forums/#{post.topic.forum}/topics/#{post.topic}?#{[post_id: post.id]}" <>
              "#post_#{post.id}"
        )

      {:error, %Ecto.Changeset{}} ->
        conn
        |> put_flash(:error, "Invalid anonymity setting.")
        |> redirect(to: ~p"/")

      error ->
        error
    end
  end
end
