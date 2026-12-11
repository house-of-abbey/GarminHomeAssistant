[Home](../README.md) | [Switches](Switches.md) | [Actions](Actions.md) | [Templates](Templates.md) | [Numeric](Numeric.md) | [Select](Select.md) | [Light](Light.md) | [Glance](Glance.md) | [Background Service](../BackgroundService.md) | [Wi-Fi](../Wi-Fi.md) | [HTTP Headers](../HTTP_Headers.md) | [Trouble Shooting](../TroubleShooting.md) | [Version History](../HISTORY.md)

# Light

A single page controller for a Home Assistant `light` entity: power, brightness, colour and colour temperature, all on one screen.

The ring around the screen is split into up to three arcs, and the centre disc is the power button.

* **Brightness**: the light's own colour, from dim to full, 10% to 100%.
* **Colour**: twelve hues at full saturation, sent as `hs_color`.
* **White**: warm to cool colour temperatures across the light's own range, sent as `color_temp_kelvin`.
* **Power**: the centre disc, filled with the light's current colour and showing its brightness while it is on.

Only the arcs the light supports are shown, taken from its `supported_color_modes` attribute. A dimmable bulb gets a single brightness ring, a tunable white bulb gets brightness and white, and a colour bulb gets all three. A plain on/off light gets just the power button. The colour temperature range is read from the light's `min_color_temp_kelvin` and `max_color_temp_kelvin` attributes, so there is nothing to configure.

Colour and white are alternatives, a light is in one mode or the other, so only the arc the light is using has a marker. Tapping the other arc switches the light to it.

Changes are applied live, there is no confirmation step. Each change waits a little over half a second for further changes, then all of them are sent in a single `light.turn_on` call, so stepping through brightness levels does not flood the light. Leaving the page sends anything still waiting. Changing brightness or colour while the light is off turns it on.

The drawing uses no images, so it is light on memory and works on modest devices.

> [!IMPORTANT]
> This functionality is excluded from older devices with limited (~98kB) memory, Descent G1 (`descentg1`), Instinct 2 (`instinct2`), Instinct 2S (`instinct2s`), Instinct 2X (`instinct2x`) and Instinct Crossover (`instinctcrossover`), and from devices with monochrome screens, Instinct 3 Solar 45mm (`instinct3solar45mm`) and Instinct E (`instincte40mm`, `instincte45mm`).

## Controls

| Input                     | Effect                                                              |
|---------------------------|---------------------------------------------------------------------|
| Tap an arc                | Set that control to the value tapped.                               |
| Tap the centre disc       | Turn the light on or off.                                           |
| Swipe up / down           | Adjust the last control tapped, or brightness to begin with.        |
| Start / Select button     | Move the focus: power, brightness, colour, white, and round again.  |
| Up / Down buttons         | Adjust the focused control. On power, Up turns on and Down off.     |
| Back button, swipe right  | Leave the controller.                                               |

The focused control has the larger marker, or a white ring around the power button.

## Example

Only the entity is required.

```json
{
  "name": "Lamp",
  "type": "light",
  "entity": "light.living_room_lamp"
}
```

The menu item shows the brightness while the light is on, or its state otherwise. Like other menu items, a `content` template replaces this.

## Additional Data

Any fixed `data` is merged into every `light.turn_on` call, for example a transition time.

```json
{
  "name": "Bedroom",
  "content": "{{ states('light.bedroom') }}",
  "type": "light",
  "entity": "light.bedroom",
  "tap_action": {
    "data": {
      "transition": 1
    }
  }
}
```

## Limitations

* Changes are sent as they are made, so `confirm`, `pin` and `exit` are not available on this menu item type.
* Wi-Fi/LTE execution is not supported, the controller needs the phone connection.
* Colours are offered at full saturation only, so pastel shades are not available from the colour arc. Use the white arc for whites.
