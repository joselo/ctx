defmodule Ctx.FormField do
  alias ExRatatui.Style
  alias ExRatatui.Widgets.TextInput
  alias ExRatatui.Widgets.Block
  alias ExRatatui.Widgets.Paragraph
  alias ExRatatui.Layout

  defstruct [:id, :input, :label, :focus]

  def form_field(%__MODULE__{} = field, changeset, area) do
    [input, errors] = Layout.split(area, :vertical, [{:length, 3}, {:min, 0}])

    input_widget =
      %TextInput{
        state: field.input,
        block: %Block{
          title: field.label,
          borders: [:all],
          border_type: :rounded,
          border_style: border_style(field.focus, field.id)
        }
      }

    errors_widget = %Paragraph{
      text: field_error(changeset, field.id),
      style: %Style{fg: :red}
    }

    [{input_widget, input}, {errors_widget, errors}]
  end

  defp field_error(changeset, field) do
    if changeset.action do
      case Keyword.get(changeset.errors, field) do
        nil -> ""
        {msg, _} -> msg
      end
    else
      ""
    end
  end

  defp border_style(focus, id) do
    if focus == id,
      do: %Style{fg: :yellow, modifiers: [:bold]},
      else: %Style{fg: :dark_gray}
  end
end

defmodule Ctx.Form do
  @moduledoc false

  use ExRatatui.App

  alias ExRatatui.Event
  alias ExRatatui.Layout
  alias ExRatatui.Style
  alias ExRatatui.Layout.Rect
  alias ExRatatui.Widgets.TextInput
  alias ExRatatui.Widgets.Block
  alias ExRatatui.Widgets.Paragraph
  alias Ctx.Factura
  alias Ctx.FormField

  require Logger

  @impl true
  def mount(_opts) do
    {:ok,
     %{
       inputs: %{
         cedula: ExRatatui.text_input_new()
       },
       focus: :cedula,
       changeset: Factura.changeset(%{})
     }}
  end

  @impl true
  def render(state, frame) do
    area = %Rect{x: 0, y: 0, width: frame.width, height: frame.height}

    cedula_field =
      FormField.form_field(
        %FormField{
          id: :cedula,
          input: state.inputs.cedula,
          label: "Cédula",
          focus: state.focus
        },
        state.changeset,
        area
      )

    cedula_field
  end

  @impl true
  def handle_event(%Event.Key{code: "esc", kind: "press"}, state) do
    System.stop()
    {:stop, state}
  end

  def handle_event(%Event.Key{code: "enter", kind: "press"}, state) do
    changeset = Factura.changeset(build_attrs(state))

    case changeset do
      %Ecto.Changeset{valid?: true} ->
        Logger.debug("válido: #{inspect(changeset.changes)}")

        {:noreply, %{state | changeset: changeset}}

      %Ecto.Changeset{} = changeset ->
        changeset = %{changeset | action: :insert}
        Logger.debug("changeset errors: #{inspect(changeset.errors)}")

        {:noreply, %{state | changeset: changeset}}
    end
  end

  @impl true
  def handle_event(%Event.Key{code: code, kind: "press"}, state) do
    ExRatatui.text_input_handle_key(state.inputs[state.focus], code)

    attrs = build_attrs(state)

    changeset = %{Factura.changeset(attrs) | action: :validate}

    {:noreply, %{state | changeset: changeset}}
  end

  def handle_event(_event, state), do: {:noreply, state}

  defp build_attrs(state) do
    Enum.reduce(state.inputs, %{}, fn {input_key, input}, acc ->
      Map.put(acc, input_key, ExRatatui.text_input_get_value(input))
    end)
  end
end
