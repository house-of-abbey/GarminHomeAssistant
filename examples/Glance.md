[Home](../README.md) | [Switches](Switches.md) | [Actions](Actions.md) | [Templates](Templates.md) | [Numeric](Numeric.md) | [Select](Select.md) | [Light](Light.md) | [Glance](Glance.md) | [Background Service](../BackgroundService.md) | [Wi-Fi](../Wi-Fi.md) | [HTTP Headers](../HTTP_Headers.md) | [Trouble Shooting](../TroubleShooting.md) | [Version History](../HISTORY.md)

# Glance

Since [version 2.30](../History.md), it is possible to override the text displayed on the Glance view. This page explains how to customise the text.

## Status View

The status view displays the accessibility of HomeAssistant API to indicate if there's a problem.

<img src="../images/Venu2_glance_default.png" width="200" title="Venu 2 Default Glance"/>

When API is inaccessible the field will turn red.

## Customised View

In order to customise the Glance view you need to add a `glance` field to the top level of the JSON menu file as illustrated here:

```json
{
  "$schema": "https://raw.githubusercontent.com/house-of-abbey/GarminHomeAssistant/main/config.schema.json",
  "title": "Home",
  "glance": {
    "type": "info",
    "content": "Text: {% .. %}"
  },
  "items": [...]
}
```

For example:

<img src="../images/Venu2_glance_custom.png" width="200" title="Venu 2 Customised Glance"/>

```json
{
  "$schema": "https://raw.githubusercontent.com/house-of-abbey/GarminHomeAssistant/main/config.schema.json",
  "glance": {
    "type": "info",
    "content": "Solar Battery: {{ states('sensor.battery_capacity_charge') }}%"
  },
  :
}
```

The 'status' view will persist showing until the API becomes available as without the API the custom template cannot be evaluated.

It takes a moment to evaluate the template. Until then, the Glance view starts with the text of the previous one for up to 10 seconds. The background service can [keep this text recent](../BackgroundService.md#refreshing-the-glance-and-the-menu), which is off by default.

You may make this as complicated as you like! But you have limited space and only ASCII text characters. **It is essential to turn on menu caching in order to display of the template**. This is a change in v3.11 where multiple users are now making larger JSON menus than was originally envisaged for this watch application. As a result the Glance view would fail with an untrapable (fatal) _"Error: Out Of Memory Error"_. A work around is to pull out the glance subsection of the menu and cache that separately during execution of the full application, but that means any changes to the customised Glance view do not show until after the full application has been run.

> [!IMPORTANT]
> Sadly support for special characters like 🌞🔋⛅🪫 in the glance view is device dependent. For example they are not available on a Venu2 device but are available on a Venu X1 device. The application documentation shows them displaying in menu items. Only ASCII text appears to be universally supported by the Garmin Connect IQ (as you might hope). This is not something we have any control over, please do not request this to be "fixed".

It is possible to revert to the default glance content without deleting the template by changing the `type` to `status`.

```json
{
  "$schema": "https://raw.githubusercontent.com/house-of-abbey/GarminHomeAssistant/main/config.schema.json",
  "title": "Home",
  "glance": {
    "type": "status",
    "content": "Text: {% .. %}"
  },
  "items": [...]
}
```

So the glance view object has a `type` field with two possible values: `info` and `status`. When the type is `status` the `content` field is not required.

## Instinct 3 Solar and Instinct E

These watches have a small monochrome glance and only 32 kB of memory for it, so they have a simpler layout. In addition to `content` they support three optional fields:

| Field     | Position               | Purpose                                                                                       |
|:----------|:-----------------------|:----------------------------------------------------------------------------------------------|
| `title`   | First line, left       | Name to show. The default is the application's name.                                          |
| `value`   | First line, right      | Short text, e.g. a percentage or a temperature.                                               |
| `bar`     | Between the text lines | A number from 0 to 100, drawn as a horizontal bar. No bar is drawn if it is not a number.     |
| `content` | Last line              | The same field as for all other watches. Only a single line fits, longer text is truncated.   |

All of them are templates. Other watches ignore the additional fields, therefore the same menu can be used for all of them. For example, a home battery:

```json
{
  "$schema": "https://raw.githubusercontent.com/house-of-abbey/GarminHomeAssistant/main/config.schema.json",
  "glance": {
    "type": "info",
    "title": "My Home",
    "value": "{{ states('sensor.battery') }}%",
    "bar": "{{ states('sensor.battery') }}",
    "content": "{% if is_state('binary_sensor.grid', 'on') %}Grid OK{% else %}On battery{% endif %}"
  },
  :
}
```

| Grid is on, the battery is full | Grid is off, 40% is left | Instinct E with another `content`, 85% is left |
|:-------------------------------:|:------------------------:|:----------------------------------------------:|
| <img src="../images/Instinct3Solar_glance_full.png" width="220" title="Instinct 3 Solar glance, grid is on"/> | <img src="../images/Instinct3Solar_glance_battery.png" width="220" title="Instinct 3 Solar glance, on battery"/> | <img src="../images/InstinctE_glance_outage.png" width="220" title="Instinct E glance, time of the next outage"/> |

With `content` only, and when the API is not available:

| `"content": "Solar Battery: {{ ... }}%"` | API not available |
|:----------------------------------------:|:-----------------:|
| <img src="../images/Instinct3Solar_glance_content_only.png" width="220" title="Instinct 3 Solar glance with content only"/> | <img src="../images/Instinct3Solar_glance_no_api.png" width="220" title="Instinct 3 Solar glance without API"/> |

> [!NOTE]
> Keep these templates short, as they are loaded into the glance's memory too. A total of 2,000 characters works, 4,000 characters do not.

## Displayed Errors

The following shows the status Glance view when the API not available at the specified URL.

<img src="../images/Venu2_glance_no_api.png" width="200" title="Venu 2 Glance showing errors"/>

It is possible to loose connectivity with your HomeAssistant API after connecting and evaluating the Glance template. When the API connection is re-established, the Glance view will update.

<img src="../images/Venu2_glance_no_bt.png" width="200" title="Venu 2 Glance showing lost connectivity"/>
