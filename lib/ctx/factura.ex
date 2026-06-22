defmodule Ctx.Factura do
  use Ecto.Schema
  import Ecto.Changeset

  embedded_schema do
    field(:cedula, :string)
    field(:fecha_emision, :string)

    embeds_many(:items, Ctx.FacturaItem)
  end

  def changeset(attrs) do
    %__MODULE__{}
    |> cast(attrs, [:cedula, :fecha_emision])
    |> validate_required([:cedula, :fecha_emision])
    |> validate_format(:fecha_emision, ~r/^\d{2}\/\d{2}\/\d{4}$/)
    |> cast_embed(:items)
  end
end
