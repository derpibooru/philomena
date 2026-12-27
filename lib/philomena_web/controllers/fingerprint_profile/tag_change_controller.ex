defmodule PhilomenaWeb.FingerprintProfile.TagChangeController do
  use PhilomenaWeb, :controller

  alias Philomena.TagChanges
  alias Philomena.TagChanges.TagChangePage

  action_fallback PhilomenaWeb.FallbackController

  def index(conn, %{"fingerprint_profile_id" => fingerprint} = params) do
    case TagChanges.list_fingerprint_tag_changes(
           conn.assigns.actor,
           fingerprint,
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

  defp index(conn, page, fingerprint, changeset) do
    path = ~p"/fingerprint_profiles/#{fingerprint}/tag_changes"

    conn
    |> put_view(PhilomenaWeb.TagChangeView)
    |> render("index.html",
      title: "Tag Changes for Fingerprint `#{fingerprint}'",
      path: path,
      pagination_route: fn query -> "#{path}?#{Plug.Conn.Query.encode(query)}" end,
      tag_changes: page && page.tag_changes,
      added_query: page && page.added_query,
      removed_query: page && page.removed_query,
      changeset: changeset
    )
  end
end
