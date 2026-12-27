defmodule PhilomenaWeb.Profile.TagChangeController do
  use PhilomenaWeb, :controller

  alias Philomena.TagChanges
  alias Philomena.TagChanges.TagChangePage

  action_fallback PhilomenaWeb.FallbackController

  def index(conn, %{"profile_id" => profile_id} = params) do
    case TagChanges.list_user_tag_changes(
           conn.assigns.actor,
           profile_id,
           params,
           conn.assigns.pagination
         ) do
      {:ok, %TagChangePage{} = page, changeset} ->
        index(conn, page, page.target, changeset)

      {:error, target, %Ecto.Changeset{} = changeset} ->
        index(conn, nil, target, changeset)

      error ->
        error
    end
  end

  defp index(conn, page, user, changeset) do
    path = ~p"/profiles/#{user}/tag_changes"

    conn
    |> put_view(PhilomenaWeb.TagChangeView)
    |> render("index.html",
      title: "Tag Changes for User `#{user.name}'",
      path: path,
      pagination_route: fn query -> "#{path}?#{Plug.Conn.Query.encode(query)}" end,
      tag_changes: page && page.tag_changes,
      added_query: page && page.added_query,
      removed_query: page && page.removed_query,
      changeset: changeset
    )
  end
end
