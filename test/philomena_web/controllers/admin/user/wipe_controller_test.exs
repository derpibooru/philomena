defmodule PhilomenaWeb.Admin.User.WipeControllerTest do
  use PhilomenaWeb.ConnCase, async: true

  import Philomena.UsersFixtures
  alias Philomena.ModerationLogs.ModerationLog
  alias Philomena.Repo

  describe "POST /admin/users/:user_id/wipe authorization" do
    test "redirects anonymous users to login", %{conn: conn} do
      target = confirmed_user_fixture()
      conn = post(conn, ~p"/admin/users/#{target.slug}/wipe")
      assert redirected_to(conn) == ~p"/sessions/new"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "must log in"
    end

    test "rejects a regular user", %{conn: conn} do
      target = confirmed_user_fixture()
      %{conn: conn} = register_and_log_in_user(%{conn: conn})
      conn = post(conn, ~p"/admin/users/#{target.slug}/wipe")
      assert redirected_to(conn) == "/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You can't access that page."
    end
  end

  describe "POST /admin/users/:user_id/wipe" do
    setup [:register_and_log_in_admin]

    test "performs a PII wipe when requested", %{conn: conn} do
      target = confirmed_user_fixture()
      conn = post(conn, ~p"/admin/users/#{target.slug}/wipe?scope=account_and_pii")
      wiped = Repo.reload!(target)
      assert wiped.slug != target.slug
      assert redirected_to(conn) == ~p"/profiles/#{wiped}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Account successfully wiped"
      assert Repo.one!(ModerationLog).body =~ "queued PII wipe"
    end

    test "wipes only the account when requested", %{conn: conn} do
      target = confirmed_user_fixture()
      conn = post(conn, ~p"/admin/users/#{target}/wipe?scope=account")
      wiped = Repo.reload!(target)
      assert wiped.deleted_at
      assert redirected_to(conn) == ~p"/profiles/#{wiped}"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Account successfully wiped"
      refute Repo.one!(ModerationLog).body =~ "queued PII wipe"
    end

    test "redirects with the not-found flash for an unknown slug", %{conn: conn} do
      conn = post(conn, ~p"/admin/users/no-such-user/wipe")

      assert redirected_to(conn) == "/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Couldn't find"
    end
  end

  describe "POST /admin/users/:user_id/wipe as a plain moderator" do
    setup [:register_and_log_in_moderator]

    test "is denied to a plain moderator", %{conn: conn} do
      target = confirmed_user_fixture()
      conn = post(conn, ~p"/admin/users/#{target.slug}/wipe")
      assert redirected_to(conn) == "/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You can't access that page."
      refute Repo.reload!(target).deleted_at
    end
  end
end
