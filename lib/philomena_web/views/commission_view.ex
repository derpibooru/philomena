defmodule PhilomenaWeb.CommissionView do
  use PhilomenaWeb, :view

  alias Philomena.Commissions.Commission
  alias Philomena.Commissions.QueryForm

  def categories, do: [[key: "-", value: ""] | Commission.categories()]
  def types, do: Commission.types()

  def commission_scope(%Ecto.Changeset{data: %QueryForm{} = query_form}) do
    Map.take(query_form, [:seed, :item_type, :category, :keywords, :price_min, :price_max])
  end
end
