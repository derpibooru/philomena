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

  describe "fuzzy matching" do
    test "truncates fractional edit distances" do
      assert matches?("fluttersho~0.8", %{tags: "fluttersho"})
      refute matches?("fluttersho~0.8", %{tags: "fluttershy"})
    end

    test "handles integer edit distances and clamps to two" do
      assert matches?("fluttersho~0", %{tags: "fluttersho"})
      refute matches?("fluttersho~0", %{tags: "fluttershy"})

      assert matches?("fluttersho~1", %{tags: "fluttersho"})
      assert matches?("fluttersho~1", %{tags: "fluttershy"})

      assert matches?("fluttershy~2", %{tags: "fluttersho"})
      assert matches?("fluttershy~2", %{tags: "clutterspy"})
      refute matches?("fluttershy~2", %{tags: "clutterspi"})

      assert matches?("fluttershy~3", %{tags: "flittersho"})
      refute matches?("fluttershy~3", %{tags: "flutter"})
    end

    test "operates on codepoints, not bytes" do
      assert matches?("🦊~1", %{tags: "🐴"})
      assert matches?("a🦊~1", %{tags: "a🐴"})
      refute matches?("a🦊~1", %{tags: "b🐴"})
      assert matches?("a🦊~2", %{tags: "🐴b"})
    end
  end
end
