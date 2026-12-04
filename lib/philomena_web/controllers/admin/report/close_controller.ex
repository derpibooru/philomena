defmodule PhilomenaWeb.Admin.Report.CloseController do
  use PhilomenaWeb, :controller

  alias Philomena.Reports

  action_fallback PhilomenaWeb.FallbackController

  def create(conn, %{"report_id" => report_id} = params) do
    case Reports.create_report_close(conn.assigns.actor, report_id) do
      {:ok, report} when is_map_key(params, "inline") ->
        conn
        |> put_view(PhilomenaWeb.Admin.ReportView)
        |> render("_report.html", layout: false, report: report)

      {:ok, _report} ->
        conn
        |> put_flash(:info, "Successfully closed report")
        |> redirect(to: ~p"/admin/reports")

      {:error, %Ecto.Changeset{}} when is_map_key(params, "inline") ->
        conn
        |> put_flash(:error, "Failed to close report")
        |> send_resp(:multiple_choices, "")

      {:error, %Ecto.Changeset{data: report}} ->
        conn
        |> put_flash(:error, "Failed to close report")
        |> redirect(to: ~p"/admin/reports/#{report}")

      error ->
        error
    end
  end

  def delete(conn, %{"report_id" => report_id} = params) do
    case Reports.delete_report_close(conn.assigns.actor, report_id) do
      {:ok, report} when is_map_key(params, "inline") ->
        conn
        |> put_view(PhilomenaWeb.Admin.ReportView)
        |> render("_report.html", layout: false, report: report)

      {:ok, _report} ->
        conn
        |> put_flash(:info, "Successfully reopened report")
        |> redirect(to: ~p"/admin/reports")

      {:error, %Ecto.Changeset{}} when is_map_key(params, "inline") ->
        conn
        |> put_flash(:error, "Failed to reopen report")
        |> send_resp(:multiple_choices, "")

      {:error, %Ecto.Changeset{data: report}} ->
        conn
        |> put_flash(:error, "Failed to reopen report")
        |> redirect(to: ~p"/admin/reports/#{report}")

      error ->
        error
    end
  end
end
