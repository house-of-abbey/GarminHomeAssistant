[Home](../README.md) | [Switches](Switches.md) | [Actions](Actions.md) | [Templates](Templates.md) | [Numeric](Numeric.md) | [Select](Select.md) | [Light](Light.md) | [Glance](Glance.md) | [Background Service](../BackgroundService.md) | [Wi-Fi](../Wi-Fi.md) | [HTTP Headers](../HTTP_Headers.md) | [Trouble Shooting](../TroubleShooting.md) | [Version History](../HISTORY.md)

# Select

Provides an option picker in order to select from a list of options. Supports both Home Assistant `select` and `input_select` entities, or manually configured options.

For an alternative that cycles through values instead of opening a picker, see [Tap Action Selects](Actions.md#selects).

> [!IMPORTANT]
> This functionality is excluded from the following older devices with limited (~98kB) memory: Descent G1 (`descentg1`), Instinct 2 (`instinct2`), Instinct 2S (`instinct2s`), Instinct 2X (`instinct2x`), and Instinct Crossover (`instinctcrossover`). Please upgrade your device for the select menu functionality.

## Select Entity

The simplest form uses a `select` entity. The available options are automatically fetched from the entity's `options` attribute, and the current selection is displayed as a sub-label.

```json
{
  "name": "Wash Cycle",
  "type": "select",
  "entity": "select.washing_machine_cycle"
}
```

The action defaults to `select.select_option` and the data attribute defaults to `option`, so no `tap_action` is needed for the basic case.

## Input Select Entity

Works identically for `input_select` entities. The action automatically defaults to `input_select.select_option`.

```json
{
  "name": "Theme",
  "type": "select",
  "entity": "input_select.theme"
}
```

## Content Template

Like other menu items, you can use a `content` template to customise the sub-label display.

```json
{
  "name": "HVAC Mode",
  "content": "Currently: {{ states('select.hvac_mode') }}",
  "type": "select",
  "entity": "select.hvac_mode"
}
```

## Manual Options

When the entity does not provide an `options` attribute, or when you want to override the available choices, specify them in the `tap_action`. Each option can be a `value`/`label` pair (the label is shown on the watch, the value is sent to the service), or a plain string used as both.

```json
{
  "name": "Scene",
  "type": "select",
  "entity": "input_select.scene",
  "tap_action": {
    "options": [
      { "value": "movie", "label": "Movie Night" },
      { "value": "dinner", "label": "Dinner" },
      { "value": "bright", "label": "Bright" }
    ]
  }
}
```

Plain strings are also accepted:

```json
{
  "name": "Scene",
  "type": "select",
  "entity": "input_select.scene",
  "tap_action": {
    "options": ["Movie Night", "Dinner", "Bright"]
  }
}
```

## Generalising

If you wish to use the select menu item on something that is neither a `select` nor `input_select` entity, then a little more effort is required. Here's an example for an ESP32 driven addressable LED string.

```json
{
  "name": "LED Effect",
  "type": "select",
  "entity": "light.string_lights",
  "tap_action": {
    "action": "light.turn_on",
    "options": "effect_list",
    "attribute": "effect",
    "data_attribute": "effect"
  }
}
```

## Custom Action

You can override the action, data attribute, and provide additional data. This allows using the select picker with any entity domain.

```json
{
  "name": "Fan Speed",
  "type": "select",
  "entity": "fan.living_room",
  "tap_action": {
    "action": "fan.set_preset_mode",
    "data_attribute": "preset_mode",
    "options": [
      { "value": "auto", "label": "Auto" },
      { "value": "low", "label": "Low" },
      { "value": "medium", "label": "Medium" },
      { "value": "high", "label": "High" }
    ]
  }
}
```

## Tap Action Fields

The `tap_action` object for a `select` item supports the following fields.

Field            | Purpose                                                                     | Default                   |
-----------------|-----------------------------------------------------------------------------|---------------------------|
`action`         | The Home Assistant action to call.                                          | `select.select_option` or `input_select.select_option` based on entity domain. |
`data`           | Fixed parameters merged into the action call.                               | `{}`                      |
`attribute`      | The attribute on the entity that holds the state to be read.                | `option`                  |
`data_attribute` | The attribute on the action call that sets the state.                       | `option`                  |
`options`        | Either an attribute string containing the list of options, or a manually specified array of options. Each array item is either `{"value", "label"}` or a plain string. If omitted, options are fetched from the entity's `options` attribute. | Entity attribute |
`confirm`        | Confirmation before execution. Boolean or custom message string.            | `false`                   |
`pin`            | PIN confirmation before execution. Requires touch screen.                   | `false`                   |
`exit`           | Exit the application after selection.                                       | `false`                   |

## Confirmation

Like other actionable items, you can require confirmation or a PIN before the action is executed.

```json
{
  "name": "Alarm Mode",
  "type": "select",
  "entity": "select.alarm_mode",
  "tap_action": {
    "confirm": "Change alarm mode?",
    "options": ["Home", "Away", "Night", "Off"]
  }
}
```

## Credits

With thanks to [@abstractionnl](https://github.com/abstractionnl) for contributing this solution via pull request [375](https://github.com/house-of-abbey/GarminHomeAssistant/pull/375).
