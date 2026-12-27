defmodule PhilomenaQuery.Parse.Evaluator do
  @moduledoc """
  Tools to evaluate whether a search query matches a document.
  """

  # TODO: rethink the necessity of this module.
  # Can we do this in the search engine instead?

  alias Philomena.Native

  @doc """
  Check whether a hit is matched by a query.

  - `doc` - a document definition. This could be returned by the index's `as_json/1` function.
  - `query` - a search query

  ## Example

      iex> Evaluator.hits?(def, %{term: %{tags: "safe"}})
      true

  """
  @spec hits?(map(), map()) :: boolean()
  def hits?(doc, query)

  def hits?(doc, %{bool: bool_query}) do
    must(doc, bool_query[:must]) and
      must(doc, bool_query[:filter]) and
      should(doc, bool_query[:should]) and
      not should(doc, bool_query[:must_not])
  end

  def hits?(doc, %{range: range_query}) do
    [{term, bounds}] = Enum.to_list(range_query)

    doc[atomify(term)]
    |> wrap()
    |> Enum.any?(fn value ->
      value = orderable_value(value)

      Enum.all?(bounds, fn
        {:gt, bound} -> value > orderable_value(bound)
        {:gte, bound} -> value >= orderable_value(bound)
        {:lt, bound} -> value < orderable_value(bound)
        {:lte, bound} -> value <= orderable_value(bound)
      end)
    end)
  end

  def hits?(doc, %{fuzzy: fuzzy_query}) do
    [{term, %{value: query_val, fuzziness: fuzziness}}] = Enum.to_list(fuzzy_query)

    fuzziness =
      fuzziness
      |> trunc()
      |> min(2)

    doc[atomify(term)]
    |> wrap()
    |> Enum.any?(fn doc_val ->
      Native.within_osa_codepoint_distance(query_val, doc_val, fuzziness)
    end)
  end

  def hits?(doc, %{wildcard: wildcard_query}) do
    [{term, query_val}] = Enum.to_list(wildcard_query)
    query_re = wildcard_to_regex(query_val)

    wrap(doc[atomify(term)])
    |> Enum.any?(&Regex.match?(query_re, &1 || ""))
  end

  def hits?(doc, %{match_phrase: phrase_query}) do
    # This is wildly inaccurate but practically unavoidable as
    # there is no good reason to import a term stemmer
    [{term, query_val}] = Enum.to_list(phrase_query)

    wrap(doc[atomify(term)])
    |> Enum.any?(&String.contains?(&1, query_val))
  end

  def hits?(_doc, %{nested: _}) do
    # No way to tell without a wildly expensive database query
    false
  end

  def hits?(doc, %{term: term_query}) do
    [{term, query_val}] = Enum.to_list(term_query)

    wrap(doc[atomify(term)])
    |> Enum.member?(query_val)
  end

  def hits?(doc, %{terms: terms_query}) do
    [{term, query_vals}] = Enum.to_list(terms_query)

    wrap(doc[atomify(term)])
    |> Enum.any?(&Enum.member?(query_vals, &1))
  end

  def hits?(_doc, %{match_all: %{}}), do: true
  def hits?(_doc, %{match_none: %{}}), do: false
  def hits?(doc, %{function_score: %{query: query}}), do: hits?(doc, query)

  defp must(_doc, nil), do: true
  defp must(doc, queries) when is_list(queries), do: Enum.all?(queries, &hits?(doc, &1))
  defp must(doc, query), do: hits?(doc, query)

  defp should(_doc, nil), do: false
  defp should(doc, queries) when is_list(queries), do: Enum.any?(queries, &hits?(doc, &1))
  defp should(doc, query), do: hits?(doc, query)

  defp wrap(list) when is_list(list), do: list
  defp wrap(object), do: [object]

  defp atomify(atom) when is_atom(atom), do: atom
  defp atomify(string) when is_binary(string), do: String.to_existing_atom(string)

  defp orderable_value(%DateTime{} = value), do: DateTime.to_unix(value, :microsecond)
  defp orderable_value(value), do: value

  # The user input to Regex compilation sanitized by construction
  # sobelow_skip ["DOS.Regex"]
  defp wildcard_to_regex(input) do
    re =
      input
      # escape regex metacharacters
      |> String.replace(~r/([.+^$\[\]\\\(\){}|-])/, "\\\\\\1")
      # * -> .* (kleene star)
      |> String.replace(~r/([^\\]|[^\\](?:\\\\)+)\*/, "\\1.*")
      # * -> .* (kleene star)
      |> String.replace(~r/\A(?:\\\\)*\*/, ".*")
      # ? -> .? (concatenation/alternation)
      |> String.replace(~r/([^\\]|[^\\](?:\\\\)+)\?/, "\\1.?")
      # ? -> .? (concatenation/alternation)
      |> String.replace(~r/\A(?:\\\\)*\?/, ".?")

    Regex.compile!("\\A#{re}\\z", "im")
  end
end
