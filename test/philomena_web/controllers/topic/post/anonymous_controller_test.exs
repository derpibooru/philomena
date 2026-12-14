defmodule PhilomenaWeb.Topic.Post.AnonymousControllerTest do
  use PhilomenaWeb.ConnCase, async: true

  import Philomena.PostsFixtures
  import Philomena.ForumsFixtures
  import Philomena.TopicsFixtures
  import Philomena.UsersFixtures

  alias Philomena.Repo

  setup do
    forum = forum_fixture()
    topic = topic_fixture(forum)
    post = post_fixture(topic, confirmed_user_fixture())

    %{
      post: post,
      path: ~p"/forums/#{forum}/topics/#{topic}/posts/#{post}/anonymous",
      invalid_path: ~p"/forums/#{forum}/topics/#{topic}/posts/invalid/anonymous",
      anchor: ~p"/forums/#{forum}/topics/#{topic}?#{[post_id: post.id]}" <> "#post_#{post.id}"
    }
  end

  test "requires login", %{conn: conn, path: path} do
    assert redirected_to(patch(conn, path, post: %{anonymous: true})) == ~p"/sessions/new"
  end

  test "rejects regular users", %{conn: conn, path: path, post: post} do
    %{conn: conn} = register_and_log_in_user(%{conn: conn})
    conn = patch(conn, path, post: %{anonymous: true})
    assert redirected_to(conn) == "/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error) == "You can't access that page."
    refute Repo.reload!(post).anonymous
  end

  test "moderators can hide the author", %{conn: conn, path: path, anchor: anchor, post: post} do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    path = path <> "?" <> Plug.Conn.Query.encode(post: [anonymous: true])
    conn = patch(conn, path)
    assert redirected_to(conn) == anchor
    assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Post anonymity updated."
    assert Repo.reload!(post).anonymous
  end

  test "admins can reveal the author", %{conn: conn, path: path, anchor: anchor, post: post} do
    post |> Ecto.Changeset.change(anonymous: true) |> Repo.update!()
    %{conn: conn} = register_and_log_in_admin(%{conn: conn})
    assert redirected_to(put(conn, path, post: %{anonymous: "false"})) == anchor
    refute Repo.reload!(post).anonymous
  end

  test "rejects non-integer IDs", %{conn: conn, invalid_path: path} do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    conn = patch(conn, path, post: %{anonymous: true})
    assert redirected_to(conn) == "/"

    assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
             "Couldn't find what you were looking for!"
  end

  test "rejects invalid anonymity values", %{conn: conn, path: path, post: post} do
    %{conn: conn} = register_and_log_in_moderator(%{conn: conn})
    conn = patch(conn, path, post: %{anonymous: "invalid"})
    assert redirected_to(conn) == "/"
    assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Invalid anonymity setting."
    refute Repo.reload!(post).anonymous
  end
end
