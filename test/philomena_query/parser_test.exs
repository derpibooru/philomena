defmodule PhilomenaQuery.Parse.ParserTest do
  use ExUnit.Case, async: true

  alias PhilomenaQuery.Parse.Parser

  test "referenced terms exclude negated clauses and their descendants" do
    query = %{
      bool: %{
        must: [%{term: %{"tags" => "cute"}}],
        must_not: %{
          bool: %{
            should: [%{term: %{"tags" => "safe"}}],
            must_not: %{term: %{"tags" => "solo"}}
          }
        }
      }
    }

    assert Parser.referenced_term_values(query, "tags") == ["cute"]

    assert Parser.referenced_term_values(
             %{bool: %{must_not: %{term: %{"tags" => "safe"}}}},
             "tags"
           ) == []
  end

  describe "date ranges" do
    setup do
      %{parser: Parser.new(default_field: {"tags", :term}, date_fields: ["created_at"])}
    end

    test "relative dates start the requested number of units ago", %{parser: parser} do
      for {input, count, seconds} <- [
            {"2 days ago", 2, 86_400},
            {"1 hour ago", 1, 3600},
            {"3 weeks ago", 3, 604_800},
            {"0 seconds ago", 0, 1}
          ] do
        before = DateTime.utc_now()

        assert {:ok, %{range: %{"created_at" => %{gte: lower, lt: upper}}}} =
                 Parser.parse(parser, "created_at:" <> input)

        now = DateTime.add(lower, count * seconds)
        assert DateTime.compare(before, now) != :gt
        assert DateTime.compare(now, DateTime.utc_now()) != :gt
        assert DateTime.diff(upper, lower) == seconds
      end
    end
  end
end
