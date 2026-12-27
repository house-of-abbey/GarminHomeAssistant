# Device Support & Characterisation

A page just to note a practical limit on support for some older devices.

## Application Memory Usage

On an `instinct2x` device:

| Version | Free Memory (bytes) on `instinct2x`| Free Memory (bytes) on `venu2`|
|:-------:|-----------------------------------:|------------------------------:|
|   3.5   |                             62,360 |                             - |
|   3.6   |                             65,696 |                        53,832 |

A user has reported a maximum of 26 items with Ver 3.5. This measurement has shown that each menu item requires about 1.0~1.2 kB. Using the worked example below it is possible to predict how many menu items your particular device might be able to support by using indicative figures.

## Worked Example

As a worked example, for Ver 3.6 working on an `instinct2x` device:

| Feature                              | Memory (bytes) | Cost (bytes) |
|:-------------------------------------|---------------:|-------------:|
| Declared available to application    |         98,304 |              |
| Measured available to application    |         94,112 | (4,192 less) |
| Application used                     |         65,696 |              |
| Free before fetching menu definition |         28,416 |              |
| Free after fetching menu definition  |         15,792 |       12,624 |
| Free after construction              |            936 |       14,856 |

Our local test menu presently contains a mix of 28 items, consisting of nested group, toggle, tap, info and numeric items with templates. So each item requires (12,624 + 14,856) / 28 = 982 bytes.

## Glance Memory Usage

The Glance view memory statistics (in bytes, in simulation) for Ver 3.21 are:

| Measure   | `venu2` | `instinct3solar45mm` |
|:----------|--------:|---------------------:|
| Total     |  61,248 |               28,480 |
| Peak Used |  24,952 |               24,136 |
| Free      |  36,296 |                4,344 |

There is no opportunity in the code to intervene when the Glance view runs out of memory, and no way to catch this fatal error. Nor is there any way to disable the Glance view on a device by device basis. So watch out for the following on devices with only 32 kB of Glance memory:

* The whole of `HomeAssistantApp` is always loaded into the Glance view as it is the application's entry point. Code that is not required for a Glance view is better placed in another class.
* A class is loaded as a whole if it, or any of its members, is annotated with `(:glance)`.

Of the devices listed below with 32 kB of Glance memory, only `instinct3solar45mm`, `instincte40mm` and `instincte45mm` support a Glance view for an application like this one. For the others the compiler reports that the application type "_does not support glances_". These three devices have their own [simpler Glance view](examples/Glance.md#instinct-3-solar-and-instinct-e), selected by `excludeAnnotations` in [monkey.jungle](monkey.jungle).

This problem has been explored via a [Github issue](https://github.com/house-of-abbey/GarminHomeAssistant/issues/347).

## Repeatable Testing

We have not yet developed a standard memory test and automated reporting in CI. This task is open for contributions. Any test menu would need to only include entities known to be available on all Home Assistant instances, e.g. weather and sun entities.

```json
{
  "$schema": "https://raw.githubusercontent.com/house-of-abbey/GarminHomeAssistant/main/config.schema.json",
  "title": "Small",
  "glance": {
    "type": "info",
    "content": "Sun: {{ state_translated('sun.sun') }}"
  },
  "items": [
    {
      "name": "Sun",
      "type": "info",
      "content": "{{ state_translated('sun.sun') }}"
    }
  ]
}
```

## Garmin Devices

The following table details all the devices as at December 2026 and whether they are supported by Garmin HomeAssistant. The available application and glance memory is also detailed so that it can be compared to an application version listed above. Of particular concern are the 'Instinct' range of devices, being the smallest we currently support. New feature requests are now being vetted against how they might affect our ability to support the 'Instinct' range of devices. At some point support may have to be withdrawn in order to allow the Garmin HomeAssistant application to grow further.

| Device                     | Supported | Touch Screen | Application Memory | Glance Memory |
| :------------------------- | :-------: | :----------: | -----------------: | ------------: |
| approachs50                |     Y     |      Y       |            786,432 |        65,536 |
| approachs60                |     N     |      Y       |            131,072 |               |
| approachs62                |     N     |      Y       |          1,048,576 |               |
| approachs7042mm            |     Y     |      Y       |            786,432 |        65,536 |
| approachs7047mm            |     Y     |      Y       |            786,432 |        65,536 |
| approachs7243mm            |     Y     |      Y       |            786,432 |        65,536 |
| approachs7247mm            |     Y     |      Y       |            786,432 |        65,536 |
| d2air                      |     Y     |      Y       |          1,048,576 |               |
| d2airx10                   |     Y     |      Y       |            786,432 |        65,536 |
| d2bravo                    |     N     |      N       |             65,536 |               |
| d2bravo_titanium           |     N     |      N       |             65,536 |               |
| d2charlie                  |     N     |      N       |          1,310,720 |               |
| d2delta                    |     Y     |      N       |          1,310,720 |               |
| d2deltapx                  |     Y     |      N       |          1,310,720 |               |
| d2deltas                   |     Y     |      N       |          1,310,720 |               |
| d2mach1                    |     Y     |      Y       |            786,432 |        65,536 |
| d2mach2                    |     Y     |      Y       |            786,432 |        65,536 |
| d2mach2pro                 |     Y     |      Y       |            786,432 |        65,536 |
| descentg1                  |     Y     |      N       |             98,304 |        32,768 |
| descentg2                  |     Y     |      Y       |            786,432 |        65,536 |
| descentmk1                 |     Y     |      N       |          1,310,720 |               |
| descentmk2                 |     Y     |      N       |          1,310,720 |        32,768 |
| descentmk2s                |     Y     |      N       |          1,310,720 |        32,768 |
| descentmk343mm             |     Y     |      Y       |            786,432 |        65,536 |
| descentmk351mm             |     Y     |      Y       |            786,432 |        65,536 |
| edge1030                   |     Y     |      Y       |          1,048,576 |               |
| edge1030bontrager          |     Y     |      Y       |          1,048,576 |               |
| edge1030plus               |     Y     |      Y       |          1,048,576 |               |
| edge1040                   |     Y     |      Y       |          1,048,576 |        65,536 |
| edge1050                   |     Y     |      Y       |          1,048,576 |        65,536 |
| edge1060                   |     Y     |      Y       |          1,048,576 |        65,536 |
| edge130                    |     N     |      N       |                    |               |
| edge130plus                |     N     |      N       |                    |               |
| edge520plus                |     Y     |      N       |          1,048,576 |               |
| edge530                    |     Y     |      N       |          1,048,576 |               |
| edge540                    |     Y     |      N       |          1,048,576 |        65,536 |
| edge550                    |     Y     |      N       |          1,048,576 |        65,536 |
| edge820                    |     Y     |      Y       |          1,048,576 |               |
| edge830                    |     Y     |      Y       |          1,048,576 |               |
| edge840                    |     Y     |      Y       |          1,048,576 |        65,536 |
| edge850                    |     Y     |      Y       |          1,048,576 |        65,536 |
| edgeexplore                |     Y     |      Y       |          1,048,576 |               |
| edgeexplore2               |     Y     |      Y       |          1,048,576 |        65,536 |
| edgeexplore3               |     Y     |      Y       |          1,048,576 |        65,536 |
| edgeexplore3plus           |     Y     |      Y       |          1,048,576 |        65,536 |
| edgemtb                    |     Y     |      N       |          1,048,576 |        65,536 |
| edge_1000                  |     N     |      Y       |          1,048,576 |               |
| edge_520                   |     N     |      N       |            262,144 |               |
| enduro                     |     Y     |      N       |            131,072 |        32,768 |
| enduro3                    |     Y     |      Y       |            786,432 |        65,536 |
| enduro4                    |     Y     |      Y       |            786,432 |        65,536 |
| epix                       |     N     |      Y       |          1,048,576 |               |
| epix2                      |     Y     |      Y       |            786,432 |        65,536 |
| epix2pro42mm               |     Y     |      Y       |            786,432 |        65,536 |
| epix2pro47mm               |     Y     |      Y       |            786,432 |        65,536 |
| epix2pro47mmsystem7preview |     N     |      Y       |            786,432 |        65,536 |
| epix2pro51mm               |     Y     |      Y       |            786,432 |        65,536 |
| etrextouch                 |     Y     |      Y       |          2,359,296 |               |
| fenix3                     |     N     |      N       |             65,536 |               |
| fenix3_hr                  |     N     |      N       |             65,536 |               |
| fenix5                     |     Y     |      N       |            131,072 |               |
| fenix5plus                 |     Y     |      N       |          1,310,720 |               |
| fenix5s                    |     Y     |      N       |            131,072 |               |
| fenix5splus                |     Y     |      N       |          1,310,720 |               |
| fenix5x                    |     Y     |      N       |          1,310,720 |               |
| fenix5xplus                |     Y     |      N       |          1,310,720 |               |
| fenix6                     |     Y     |      N       |            131,072 |        32,768 |
| fenix6pro                  |     Y     |      N       |          1,310,720 |        32,768 |
| fenix6s                    |     Y     |      N       |            131,072 |        32,768 |
| fenix6spro                 |     Y     |      N       |          1,310,720 |        32,768 |
| fenix6xpro                 |     Y     |      N       |          1,310,720 |        32,768 |
| fenix7                     |     Y     |      Y       |            786,432 |        65,536 |
| fenix7pro                  |     Y     |      Y       |            786,432 |        65,536 |
| fenix7pronowifi            |     Y     |      Y       |            786,432 |        65,536 |
| fenix7s                    |     Y     |      Y       |            786,432 |        65,536 |
| fenix7spro                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix7x                    |     Y     |      Y       |            786,432 |        65,536 |
| fenix7xpro                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix7xpronowifi           |     Y     |      Y       |            786,432 |        65,536 |
| fenix843mm                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix847mm                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix8pro47mm              |     Y     |      Y       |            786,432 |        65,536 |
| fenix8solar47mm            |     Y     |      Y       |            786,432 |        65,536 |
| fenix8solar51mm            |     Y     |      Y       |            786,432 |        65,536 |
| fenix943mm                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix947mm                 |     Y     |      Y       |            786,432 |        65,536 |
| fenix9pro43mm              |     Y     |      Y       |            786,432 |        65,536 |
| fenix9pro47mm              |     Y     |      Y       |            786,432 |        65,536 |
| fenix9pro51mm              |     Y     |      Y       |            786,432 |        65,536 |
| fenix9prosolar47mm         |     Y     |      Y       |            786,432 |        65,536 |
| fenix9prosolar51mm         |     Y     |      Y       |            786,432 |        65,536 |
| fenixchronos               |     Y     |      N       |            131,072 |               |
| fenixe                     |     Y     |      Y       |            786,432 |        65,536 |
| fr165                      |     Y     |      Y       |            786,432 |        65,536 |
| fr165m                     |     Y     |      Y       |            786,432 |        65,536 |
| fr170                      |     Y     |      Y       |            786,432 |        65,536 |
| fr170m                     |     Y     |      Y       |            786,432 |        65,536 |
| fr230                      |     N     |      N       |             65,536 |               |
| fr235                      |     N     |      N       |             65,536 |               |
| fr245                      |     Y     |      N       |            131,072 |        32,768 |
| fr245m                     |     Y     |      N       |          1,310,720 |        32,768 |
| fr255                      |     Y     |      N       |            524,288 |        65,536 |
| fr255m                     |     Y     |      N       |            786,432 |        65,536 |
| fr255s                     |     Y     |      N       |            524,288 |        65,536 |
| fr255sm                    |     Y     |      N       |            786,432 |        65,536 |
| fr265                      |     Y     |      Y       |            786,432 |        65,536 |
| fr265s                     |     Y     |      Y       |            786,432 |        65,536 |
| fr45                       |     N     |      N       |                    |               |
| fr55                       |     Y     |      N       |            131,072 |        32,768 |
| fr57042mm                  |     Y     |      Y       |            786,432 |        65,536 |
| fr57047mm                  |     Y     |      Y       |            786,432 |        65,536 |
| fr630                      |     N     |      Y       |             65,536 |               |
| fr645                      |     Y     |      N       |            131,072 |               |
| fr645m                     |     Y     |      N       |          1,048,576 |               |
| fr70                       |     Y     |      Y       |            786,432 |        65,536 |
| fr735xt                    |     N     |      N       |            131,072 |               |
| fr745                      |     Y     |      N       |          1,310,720 |        32,768 |
| fr920xt                    |     N     |      N       |             65,536 |               |
| fr935                      |     Y     |      N       |            131,072 |               |
| fr945                      |     Y     |      N       |          1,310,720 |        32,768 |
| fr945lte                   |     Y     |      N       |          1,310,720 |        32,768 |
| fr955                      |     Y     |      Y       |            786,432 |        65,536 |
| fr965                      |     Y     |      Y       |            786,432 |        65,536 |
| fr970                      |     Y     |      Y       |            786,432 |        65,536 |
| garminswim2                |     N     |      N       |                    |               |
| gpsmap66                   |     Y     |      N       |          2,359,296 |               |
| gpsmap67                   |     Y     |      N       |          2,359,296 |               |
| gpsmap86                   |     N     |      N       |          2,359,296 |               |
| gpsmaph1                   |     Y     |      Y       |          2,359,296 |               |
| instinct2                  |     Y     |      N       |             98,304 |        32,768 |
| instinct2s                 |     Y     |      N       |             98,304 |        32,768 |
| instinct2x                 |     Y     |      N       |             98,304 |        32,768 |
| instinct3amoled45mm        |     Y     |      N       |            786,432 |        65,536 |
| instinct3amoled50mm        |     Y     |      N       |            786,432 |        65,536 |
| instinct3solar45mm         |     Y     |      N       |            131,072 |        32,768 |
| instinctcrossover          |     Y     |      N       |             98,304 |        32,768 |
| instinctcrossoveramoled    |     Y     |      N       |            786,432 |        65,536 |
| instincte40mm              |     Y     |      N       |            131,072 |        32,768 |
| instincte45mm              |     Y     |      N       |            131,072 |        32,768 |
| legacyherocaptainmarvel    |     Y     |      Y       |          1,048,576 |               |
| legacyherofirstavenger     |     Y     |      Y       |          1,048,576 |               |
| legacysagadarthvader       |     Y     |      Y       |          1,048,576 |               |
| legacysagarey              |     Y     |      Y       |          1,048,576 |               |
| marq2                      |     Y     |      Y       |            786,432 |        65,536 |
| marq2aviator               |     Y     |      Y       |            786,432 |        65,536 |
| marq3                      |     Y     |      Y       |            786,432 |        65,536 |
| marqadventurer             |     Y     |      N       |          1,310,720 |        32,768 |
| marqathlete                |     Y     |      N       |          1,310,720 |        32,768 |
| marqaviator                |     Y     |      N       |          1,310,720 |        32,768 |
| marqcaptain                |     Y     |      N       |          1,310,720 |        32,768 |
| marqcommander              |     Y     |      N       |          1,310,720 |        32,768 |
| marqdriver                 |     Y     |      N       |          1,310,720 |        32,768 |
| marqexpedition             |     Y     |      N       |          1,310,720 |        32,768 |
| marqgolfer                 |     Y     |      N       |          1,310,720 |        32,768 |
| montana7xx                 |     Y     |      Y       |          2,359,296 |               |
| oregon7xx                  |     N     |      Y       |          2,359,296 |               |
| rino7xx                    |     N     |      Y       |          2,359,296 |               |
| system8preview             |     N     |      Y       |            786,432 |        65,536 |
| venu                       |     Y     |      Y       |          1,048,576 |               |
| venu2                      |     Y     |      Y       |            786,432 |        65,536 |
| venu2plus                  |     Y     |      Y       |            786,432 |        65,536 |
| venu2s                     |     Y     |      Y       |            786,432 |        65,536 |
| venu3                      |     Y     |      Y       |            786,432 |        65,536 |
| venu3s                     |     Y     |      Y       |            786,432 |        65,536 |
| venu441mm                  |     Y     |      Y       |            786,432 |        65,536 |
| venu445mm                  |     Y     |      Y       |            786,432 |        65,536 |
| venud                      |     Y     |      Y       |          1,048,576 |               |
| venusq                     |     Y     |      Y       |            131,072 |               |
| venusq2                    |     Y     |      Y       |            786,432 |        65,536 |
| venusq2m                   |     Y     |      Y       |            786,432 |        65,536 |
| venusqm                    |     Y     |      Y       |          1,048,576 |               |
| venux1                     |     Y     |      Y       |            786,432 |        65,536 |
| vivoactive                 |     N     |      Y       |             65,536 |               |
| vivoactive3                |     Y     |      Y       |            131,072 |               |
| vivoactive3d               |     N     |      Y       |            131,072 |               |
| vivoactive3m               |     Y     |      Y       |          1,048,576 |               |
| vivoactive3mlte            |     Y     |      Y       |          1,048,576 |               |
| vivoactive4                |     Y     |      Y       |          1,048,576 |               |
| vivoactive4s               |     Y     |      Y       |          1,048,576 |               |
| vivoactive5                |     Y     |      Y       |            786,432 |        65,536 |
| vivoactive6                |     Y     |      Y       |            786,432 |        65,536 |
| vivoactive_hr              |     N     |      Y       |            131,072 |               |
| vivolife                   |     N     |      Y       |                    |               |

## Credits

With thanks to [@fastiuk](https://github.com/fastiuk) for contributions that have reduced the code footprint so the Instinct devices are less strained.
