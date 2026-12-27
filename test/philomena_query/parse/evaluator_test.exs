defmodule PhilomenaQuery.Parse.EvaluatorTest do
  use ExUnit.Case, async: true

  alias PhilomenaQuery.Parse.Evaluator
  alias PhilomenaQuery.Parse.Parser

  defp matches?(input, doc) do
    parser = Parser.new(default_field: {"tags", :term}, date_fields: ["created_at"])
    {:ok, query} = Parser.parse(parser, input)
    Evaluator.hits?(doc, query)
  end

  describe "range interpretations" do
    test "matches .lt as strictly earlier than the referenced date" do
      refute matches?("created_at.lt:2024-05-20", %{created_at: ~U[2024-05-21T00:00:00Z]})
      refute matches?("created_at.lt:2024-05-20", %{created_at: ~U[2024-05-20T00:00:00Z]})
      assert matches?("created_at.lt:2024-05-20", %{created_at: ~U[2024-05-19T23:59:59Z]})
    end

    test "matches .lte as including the referenced date" do
      refute matches?("created_at.lte:2024-05-20", %{created_at: ~U[2024-05-21T00:00:00Z]})
      assert matches?("created_at.lte:2024-05-20", %{created_at: ~U[2024-05-20T00:00:00Z]})
      assert matches?("created_at.lte:2024-05-20", %{created_at: ~U[2024-05-19T23:59:59Z]})
    end

    test "matches .gt as strictly greater than the referenced date" do
      assert matches?("created_at.gt:2024-05-20", %{created_at: ~U[2024-05-21T00:00:00Z]})
      refute matches?("created_at.gt:2024-05-20", %{created_at: ~U[2024-05-20T00:00:00Z]})
      refute matches?("created_at.gt:2024-05-20", %{created_at: ~U[2024-05-19T23:59:59Z]})
    end

    test "matches .gte as including the referenced date" do
      assert matches?("created_at.gte:2024-05-20", %{created_at: ~U[2024-05-21T00:00:00Z]})
      assert matches?("created_at.gte:2024-05-20", %{created_at: ~U[2024-05-20T00:00:00Z]})
      refute matches?("created_at.gte:2024-05-20", %{created_at: ~U[2024-05-19T23:59:59Z]})
    end
  end
end
