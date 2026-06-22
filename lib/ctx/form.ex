defmodule Ctx.FormField do
  alias ExRatatui.Style
  alias ExRatatui.Widgets.TextInput
  alias ExRatatui.Widgets.Block
  alias ExRatatui.Widgets.Paragraph
  alias ExRatatui.Layout

  defstruct [:id, :input, :label, :focus, :placeholder]

  def form_field(%__MODULE__{} = field, changeset, area) do
    [input, errors] = Layout.split(area, :vertical, [{:length, 3}, {:min, 0}])

    input_widget =
      %TextInput{
        state: field.input,
        placeholder: field.placeholder,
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
  alias ExRatatui.Layout

  require Logger

  @fields [:cedula, :fecha_emision]

  @impl true
  def mount(_opts) do
    {:ok,
     %{
       inputs: %{
         cedula: ExRatatui.text_input_new(),
         fecha_emision: ExRatatui.text_input_new(),
         items: []
       },
       focus: :cedula,
       changeset: Factura.changeset(%{})
     }}
  end

  @impl true
  def render(state, frame) do
    area = %Rect{x: 0, y: 0, width: frame.width, height: frame.height}

    [cedula_area, fecha_area, items_area] =
      Layout.split(area, :vertical, [
        {:length, 4},
        {:length, 4},
        {:min, 0}
      ])

    cedula_field =
      FormField.form_field(
        %FormField{
          id: :cedula,
          input: state.inputs.cedula,
          label: "Cédula",
          focus: state.focus
        },
        state.changeset,
        cedula_area
      )

    fecha_emision_field =
      FormField.form_field(
        %FormField{
          id: :fecha_emision,
          input: state.inputs.fecha_emision,
          label: "Fecha de emisión",
          focus: state.focus,
          placeholder: "dd/mm/aaaa"
        },
        state.changeset,
        fecha_area
      )

    item_fields =
      if state.inputs.items == [] do
        []
      else
        constraints = Enum.map(state.inputs.items, fn _ -> {:length, 4} end)
        item_areas = Layout.split(items_area, :vertical, constraints)

        Enum.with_index(item_areas)
        |> Enum.map(fn {item_area, idx} ->
          FormField.form_field(
            %FormField{
              id: :codigo_principal,
              input: Enum.at(state.inputs.items, idx).codigo_principal,
              label: "Código principal",
              focus: if(state.focus == {:items, idx}, do: :codigo_principal, else: nil)
            },
            state.changeset,
            item_area
          )
        end)
      end

    cedula_field ++ fecha_emision_field ++ List.flatten(item_fields)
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

  def handle_event(%Event.Key{code: "back_tab", kind: "press", modifiers: ["shift"]}, state) do
    {:noreply, %{state | focus: prev_focus(state.focus)}}
  end

  def handle_event(%Event.Key{code: "tab", kind: "press"}, state) do
    {:noreply, %{state | focus: next_focus(state.focus)}}
  end

  def handle_event(%Event.Key{code: "i", kind: "press", modifiers: ["alt"]}, state) do
    new_item = %{codigo_principal: ExRatatui.text_input_new()}
    items = state.inputs.items ++ [new_item]
    inputs = %{state.inputs | items: items}
    new_item_idx = {:items, length(items) - 1}

    {:noreply, %{state | inputs: inputs, focus: new_item_idx}}
  end

  def handle_event(%Event.Key{code: code, kind: "press"}, state) do
    case state.focus do
      {:items, idx} ->
        ExRatatui.text_input_handle_key(Enum.at(state.inputs.items, idx).codigo_principal, code)

      _ ->
        ExRatatui.text_input_handle_key(state.inputs[state.focus], code)
    end

    attrs = build_attrs(state)

    changeset = %{Factura.changeset(attrs) | action: :validate}

    {:noreply, %{state | changeset: changeset}}
  end

  def handle_event(_event, state), do: {:noreply, state}

  defp build_attrs(state) do
    base = %{
      cedula: ExRatatui.text_input_get_value(state.inputs.cedula),
      fecha_emision: ExRatatui.text_input_get_value(state.inputs.fecha_emision)
    }

    items =
      Enum.map(state.inputs.items, fn item ->
        %{codigo_principal: ExRatatui.text_input_get_value(item.codigo_principal)}
      end)

    Map.put(base, :items, items)
  end

  defp next_focus(current) do
    case current do
      {:items, idx} ->
        idx = Enum.find_index(@fields[:items], &(&1 == current))
        Enum.at(@fields, rem(idx + 1, 2))

      _ ->
        idx = Enum.find_index(@fields, &(&1 == current))
        Enum.at(@fields, rem(idx + 1, 2))
    end
  end

  defp prev_focus(current) do
    idx = Enum.find_index(@fields, &(&1 == current))
    Enum.at(@fields, rem(idx - 1 + length(@fields), length(@fields)))
  end
end
