defmodule Ctx.FacturaItem do
  use Ecto.Schema
  import Ecto.Changeset

  embedded_schema do
    field(:codigo_principal, :string)
  end

  def changeset(item, attrs) do
    item
    |> cast(attrs, [:codigo_principal])
    |> validate_required([:codigo_principal])
  end
end
