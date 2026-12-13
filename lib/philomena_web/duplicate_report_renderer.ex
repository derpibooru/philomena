defmodule PhilomenaWeb.DuplicateReportRenderer do
  @moduledoc """
  Renders Markdown reasons in duplicate report listings.
  """

  alias PhilomenaWeb.MarkdownRenderer

  @spec render(Scrivener.Page.t() | list(), Plug.Conn.t()) :: Scrivener.Page.t() | list()
  def render(duplicate_reports, conn) do
    reasons = Enum.map(duplicate_reports, &%{body: &1.reason || ""})
    reasons = MarkdownRenderer.render_collection(reasons, conn)

    if is_list(duplicate_reports) do
      Enum.zip(reasons, duplicate_reports)
    else
      %{duplicate_reports | entries: Enum.zip(reasons, duplicate_reports.entries)}
    end
  end
end
