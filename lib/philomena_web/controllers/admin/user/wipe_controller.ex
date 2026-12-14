defmodule PhilomenaWeb.Admin.User.WipeController do
  use PhilomenaWeb, :controller

  alias Philomena.Users

  action_fallback PhilomenaWeb.FallbackController

  def create(conn, %{"user_id" => slug} = params) do
    with {:ok, user} <- Users.create_user_wipe(conn.assigns.actor, slug, scope(params)) do
      conn
      |> put_flash(:info, "Account successfully wiped.")
      |> redirect(to: ~p"/profiles/#{user}")
    end
  end

  defp scope(params) do
    case Map.get(params, "scope") do
      "account_and_pii" -> :account_and_pii
      _ -> :account
    end
  end
end
