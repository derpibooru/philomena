defmodule PhilomenaWeb.UnlockControllerTest do
  use PhilomenaWeb.ConnCase, async: true

  alias Philomena.Users
  alias Philomena.Repo
  alias Phoenix.Flash
  import Philomena.UsersFixtures

  setup do
    %{user: locked_user_fixture()}
  end

  describe "GET /unlocks/:id" do
    test "confirms the given token once", %{conn: conn, user: user} do
      token =
        extract_user_token(fn url ->
          Users.deliver_user_unlock_instructions(user, url)
        end)

      conn = get(conn, ~p"/unlocks/#{token}")
      assert redirected_to(conn) == "/"
      assert Flash.get(conn.assigns.flash, :info) =~ "Account unlocked successfully"
      refute Users.fetch_user_for_worker!(user.id).locked_at
      refute get_session(conn, :user_token)
      assert Repo.all(Users.UserToken) == []

      conn = get(conn, ~p"/unlocks/#{token}")
      assert redirected_to(conn) == "/"
      assert Flash.get(conn.assigns.flash, :error) =~ "Unlock link is invalid or it has expired"
    end

    test "does not unlock with invalid token", %{conn: conn, user: user} do
      conn = get(conn, ~p"/unlocks/oops")
      assert redirected_to(conn) == "/"
      assert Flash.get(conn.assigns.flash, :error) =~ "Unlock link is invalid or it has expired"
      assert Users.fetch_user_for_worker!(user.id).locked_at
    end
  end

  describe "when already logged in" do
    setup %{conn: conn} do
      register_and_log_in_user(%{conn: conn})
    end

    test "GET /unlocks/:id redirects to the homepage", %{conn: conn} do
      conn = get(conn, ~p"/unlocks/oops")
      assert redirected_to(conn) == "/"
      refute Flash.get(conn.assigns.flash, :error)
    end
  end
end
