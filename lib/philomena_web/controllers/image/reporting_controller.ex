defmodule PhilomenaWeb.Image.ReportingController do
  use PhilomenaWeb, :controller

  alias Philomena.DuplicateReports
  alias PhilomenaWeb.DuplicateReportRenderer

  action_fallback PhilomenaWeb.FallbackController

  def show(conn, params) do
    with {:ok, {image, dupe_reports, changeset}} <-
           DuplicateReports.new_duplicate_report(conn.assigns.actor, params["image_id"]) do
      dupe_reports = DuplicateReportRenderer.render(dupe_reports, conn)

      source_reports =
        Enum.filter(dupe_reports, fn {_, report} -> report.image_id == image.id end)

      target_reports =
        Enum.filter(dupe_reports, fn {_, report} -> report.duplicate_of_image_id == image.id end)

      expand_dupe_reports? =
        Enum.any?(dupe_reports, fn {_, report} -> report.state == "open" end)

      render(conn, "show.html",
        layout: false,
        image: image,
        dupe_reports: dupe_reports,
        expand_dupe_reports?: expand_dupe_reports?,
        source_reports: source_reports,
        target_reports: target_reports,
        changeset: changeset
      )
    end
  end
end
