defmodule Ctx.Factura do
  use Ecto.Schema
  import Ecto.Changeset

  embedded_schema do
    field(:cedula, :string)
  end

  def changeset(attrs) do
    %__MODULE__{}
    |> cast(attrs, [:cedula])
    |> validate_required([:cedula])
    |> validate_length(:cedula, min: 10, max: 13)
  end
end
