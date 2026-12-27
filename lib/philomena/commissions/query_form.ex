defmodule Philomena.Commissions.QueryForm do
  @moduledoc false

  use Ecto.Schema
  import Ecto.Changeset

  @max_seed 2 ** 32 - 1

  embedded_schema do
    field :seed, :integer
    field :item_type, :string
    field :category, {:array, :string}
    field :keywords, :string
    field :price_min, :decimal
    field :price_max, :decimal
  end

  @doc false
  def changeset(query, params \\ %{}) do
    query
    |> change(seed: :rand.uniform(@max_seed) - 1)
    |> cast(params, [:seed, :item_type, :category, :keywords, :price_min, :price_max])
    |> validate_inclusion(:seed, 0..@max_seed)
  end

  @doc false
  def scope(%__MODULE__{} = query_form) do
    default = %__MODULE__{}

    query_form
    |> Map.filter(fn {k, v} -> Map.fetch!(default, k) != v end)
    |> Map.replace_lazy(:price_min, &Decimal.to_string/1)
    |> Map.replace_lazy(:price_max, &Decimal.to_string/1)
  end
end
