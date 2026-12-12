defmodule PhilomenaWeb.Image.ComparisonControllerTest do
  use PhilomenaWeb.ConnCase, async: true

  import Philomena.ImagesFixtures

  describe "GET /images/:source_id/comparison/:target_id" do
    test "shows a report to anonymous users", %{conn: conn} do
      source = image_fixture()
      target = image_fixture()

      conn = get(conn, ~p"/images/#{source}/comparison/#{target}")
      response = html_response(conn, 200)

      # NOTE: the show page renders an SVG diff of the two images (not plain
      # /images/N links), so pin the title and the source/target caption.
      assert response =~ "Comparing images ##{source.id} and ##{target.id} - Derpibooru"
      assert response =~ "Left is source, right is target"
      _ = {source, target}
    end

    test "an unknown id redirects with the not-found flash", %{conn: conn} do
      conn = get(conn, ~p"/images/#{123_456_789}/comparison/#{123_456_790}")

      assert redirected_to(conn) == "/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Couldn't find"
    end

    test "a non-integer id redirects with the not-found flash", %{conn: conn} do
      conn = get(conn, ~p"/images/not-an-integer/comparison/not-an-integer")

      assert redirected_to(conn) == "/"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Couldn't find"
    end
  end
end
