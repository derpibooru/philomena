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

    test "matches .lt as strictly earlier than the referenced date", %{parser: parser} do
      assert {:ok, %{range: %{"created_at" => %{lt: ~U[2024-05-20T00:00:00Z]}}}} =
               Parser.parse(parser, "created_at.lt:2024-05-20")
    end

    test "matches .lte as including the referenced date", %{parser: parser} do
      assert {:ok, %{range: %{"created_at" => %{lt: ~U[2024-05-21T00:00:00Z]}}}} =
               Parser.parse(parser, "created_at.lte:2024-05-20")
    end

    test "matches .gt as strictly greater than the referenced date", %{parser: parser} do
      assert {:ok, %{range: %{"created_at" => %{gte: ~U[2024-05-21T00:00:00Z]}}}} =
               Parser.parse(parser, "created_at.gt:2024-05-20")
    end

    test "matches .gte as including the referenced date", %{parser: parser} do
      assert {:ok, %{range: %{"created_at" => %{gte: ~U[2024-05-20T00:00:00Z]}}}} =
               Parser.parse(parser, "created_at.gte:2024-05-20")
    end
  end
end
