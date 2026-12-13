defmodule PhilomenaWeb.TagInfoRenderer do
  @moduledoc """
  Renders the tag info shown above image listings.

  When a search names exactly one tag, its description and DNP conditions
  are rendered to HTML for the info row. Any other tag list passes through
  unchanged.
  """

  alias PhilomenaWeb.MarkdownRenderer

  def render_tag_info([tag], conn) do
    dnp_bodies =
      MarkdownRenderer.render_collection(
        Enum.map(tag.dnp_entries, &%{body: &1.conditions || ""}),
        conn
      )

    dnp_entries = Enum.zip(dnp_bodies, tag.dnp_entries)

    [description, mod_notes] =
      MarkdownRenderer.render_collection(
        [
          %{body: tag.description || ""},
          %{body: tag.mod_notes || ""}
        ],
        conn
      )

    {:tag_info,
     %{
       tag: tag,
       description: description,
       mod_notes: mod_notes,
       dnp_entries: dnp_entries
     }}
  end

  def render_tag_info(tags, _conn) do
    {:tag_list, tags}
  end
end
