defmodule PhilomenaWeb.Image.Comment.AnonymousControllerTest do
  use PhilomenaWeb.ConnCase, async: true

  import Philomena.CommentsFixtures
  import Philomena.ImagesFixtures
  import Philomena.UsersFixtures

  alias Philomena.Repo

  setup do
    image = image_fixture()
    comment = comment_fixture(image, confirmed_user_fixture())

    %{
      comment: comment,
      path: ~p"/images/#{image}/comments/#{comment}/anonymous",
      invalid_path: ~p"/images/#{image}/comments/invalid/anonymous",
      anchor: ~p"/images/#{comment.image_id}" <> "#comment_#{comment.id}"
    }
  end

  test "requires login", %{conn: conn, path: path} do
    assert redirected_to(patch(conn, path, comment: %{anonymous: true})) == ~p"/sessions/new"
  end

  test "rejects regular users", %{conn: conn, path: path, comment: comment} do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})
    conn = patch(conn, path, comment: %{anonymous: true})
    assert redirected_to(conn) == "/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You can't access that page."
    refute Repo.reload!(comment).anonymous
  end

  test "moderators can hide the author", %{
    conn: conn,
    path: path,
    anchor: anchor,
    comment: comment
  } do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    path = path <> "?" <> Plug.Conn.Query.encode(comment: [anonymous: true])
    conn = patch(conn, path)
    assert redirected_to(conn) == anchor
    assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Comment anonymity updated."
    assert Repo.reload!(comment).anonymous
  end

  test "admins can reveal the author", %{conn: conn, path: path, anchor: anchor, comment: comment} do
    comment |> Ecto.Changeset.change(anonymous: true) |> Repo.update!()
    %{conn: conn} = register_and_log_in_admin(%{conn: conn})
    assert redirected_to(put(conn, path, comment: %{anonymous: "false"})) == anchor
    refute Repo.reload!(comment).anonymous
  end

  test "rejects non-integer IDs", %{conn: conn, invalid_path: path} do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    conn = patch(conn, path, comment: %{anonymous: true})
    assert redirected_to(conn) == "/"

    assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
             "Couldn't find what you were looking for!"
  end

  test "rejects invalid anonymity values", %{conn: conn, path: path, comment: comment} do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    conn = patch(conn, path, comment: %{anonymous: "invalid"})
    assert redirected_to(conn) == "/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Invalid anonymity setting."
    refute Repo.reload!(comment).anonymous
  end
end
