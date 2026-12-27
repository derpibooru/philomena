defmodule PhilomenaWeb.IpProfile.TagChangeController do
  use PhilomenaWeb, :controller

  alias Philomena.TagChanges
  alias Philomena.TagChanges.TagChangePage

  action_fallback PhilomenaWeb.FallbackController

  def index(conn, %{"ip_profile_id" => ip} = params) do
    case TagChanges.list_ip_tag_changes(conn.assigns.actor, ip, params, conn.assigns.pagination) do
      {:ok, %TagChangePage{} = page, changeset} ->
        index(conn, page, to_string(page.target), changeset)

      {:error, target, %Ecto.Changeset{} = changeset} ->
        index(conn, nil, to_string(target), changeset)

      error ->
        error
    end
  end

  defp index(conn, page, ip, changeset) do
    path = ~p"/ip_profiles/#{ip}/tag_changes"

    conn
    |> put_view(PhilomenaWeb.TagChangeView)
    |> render("index.html",
      title: "Tag Changes for IP `#{ip}'",
      path: path,
      pagination_route: fn query -> "#{path}?#{Plug.Conn.Query.encode(query)}" end,
      tag_changes: page && page.tag_changes,
      added_query: page && page.added_query,
      removed_query: page && page.removed_query,
      changeset: changeset
    )
  end
end
