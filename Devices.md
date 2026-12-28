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
    },
    {
      "name": "Weather",
      "type": "info",
      "content": "{{ state_translated('weather.forecast_home') }}"
    }
  ]
}
```

Copy this file, [config.small.json](config.small.json), to make it available at a URL on your Home Assistant server.

## Garmin Devices

The following table details all the devices as at December 2026 and whether they are supported by Garmin HomeAssistant. The available application and glance memory is also detailed so that it can be compared to an application version listed above. Of particular concern are the 'Instinct' range of devices, being the smallest we currently support. New feature requests are now being vetted against how they might affect our ability to support the 'Instinct' range of devices. At some point support may have to be withdrawn in order to allow the Garmin HomeAssistant application to grow further.

| Device                     | Supported | Icon dimensions | Screen resolution | Touch Screen | Application Memory | Glance Memory |
| :------------------------- | :-------: | :-------------: | :---------------: | :----------: | -----------------: | ------------: |
| approachs50                |     Y     |     56 x 56     |     390 x 390     |      Y       |            786,432 |        65,536 |
| approachs60                |     N     |     33 x 40     |     240 x 240     |      Y       |            131,072 |               |
| approachs62                |     N     |     35 x 35     |     260 x 260     |      Y       |          1,048,576 |               |
| approachs7042mm            |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| approachs7047mm            |     Y     |     70 x 70     |     454 x 454     |      Y       |            786,432 |        65,536 |
| approachs7243mm            |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| approachs7247mm            |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| d2air                      |     Y     |     60 x 60     |     390 x 390     |      Y       |          1,048,576 |               |
| d2airx10                   |     Y     |     70 x 70     |     416 x 416     |      Y       |            786,432 |        65,536 |
| d2bravo                    |     N     |     40 x 40     |     218 x 218     |      N       |             65,536 |               |
| d2bravo_titanium           |     N     |     40 x 40     |     218 x 218     |      N       |             65,536 |               |
| d2charlie                  |     N     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| d2delta                    |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| d2deltapx                  |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| d2deltas                   |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| d2mach1                    |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| d2mach2                    |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| d2mach2pro                 |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| descentg1                  |     Y     |     62 x 62     |     176 x 176     |      N       |             98,304 |        32,768 |
| descentg2                  |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| descentmk1                 |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| descentmk2                 |     Y     |     40 x 40     |     280 x 280     |      N       |          1,310,720 |        32,768 |
| descentmk2s                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| descentmk343mm             |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| descentmk351mm             |     Y     |     60 x 60     |     454 x 454     |      Y       |            786,432 |        65,536 |
| edge1030                   |     Y     |     36 x 36     |     470 x 282     |      Y       |          1,048,576 |               |
| edge1030bontrager          |     Y     |     36 x 36     |     470 x 282     |      Y       |          1,048,576 |               |
| edge1030plus               |     Y     |     36 x 36     |     470 x 282     |      Y       |          1,048,576 |               |
| edge1040                   |     Y     |     40 x 40     |     470 x 282     |      Y       |          1,048,576 |        65,536 |
| edge1050                   |     Y     |     68 x 68     |     800 x 480     |      Y       |          1,048,576 |        65,536 |
| edge1060                   |     Y     |     62 x 62     |     800 x 480     |      Y       |          1,048,576 |        65,536 |
| edge130                    |     N     |     35 x 35     |     303 x 230     |      N       |                    |               |
| edge130plus                |     N     |     35 x 35     |     303 x 230     |      N       |                    |               |
| edge520plus                |     Y     |     35 x 35     |     265 x 200     |      N       |          1,048,576 |               |
| edge530                    |     Y     |     35 x 35     |     322 x 246     |      N       |          1,048,576 |               |
| edge540                    |     Y     |     35 x 35     |     322 x 246     |      N       |          1,048,576 |        65,536 |
| edge550                    |     Y     |     56 x 56     |     600 x 420     |      N       |          1,048,576 |        65,536 |
| edge820                    |     Y     |     35 x 35     |     265 x 200     |      Y       |          1,048,576 |               |
| edge830                    |     Y     |     35 x 35     |     322 x 246     |      Y       |          1,048,576 |               |
| edge840                    |     Y     |     35 x 35     |     322 x 246     |      Y       |          1,048,576 |        65,536 |
| edge850                    |     Y     |     56 x 56     |     600 x 420     |      Y       |          1,048,576 |        65,536 |
| edgeexplore                |     Y     |     36 x 36     |     400 x 240     |      Y       |          1,048,576 |               |
| edgeexplore2               |     Y     |     36 x 36     |     400 x 240     |      Y       |          1,048,576 |        65,536 |
| edgeexplore3               |     Y     |     39 x 39     |     640 x 360     |      Y       |          1,048,576 |        65,536 |
| edgeexplore3plus           |     Y     |     39 x 39     |     640 x 360     |      Y       |          1,048,576 |        65,536 |
| edgemtb                    |     Y     |     36 x 36     |     320 x 240     |      N       |          1,048,576 |        65,536 |
| edge_1000                  |     N     |     36 x 36     |     400 x 240     |      Y       |          1,048,576 |               |
| edge_520                   |     N     |     35 x 35     |     265 x 200     |      N       |            262,144 |               |
| enduro                     |     Y     |     40 x 40     |     280 x 280     |      N       |            131,072 |        32,768 |
| enduro3                    |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| enduro4                    |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| epix                       |     N     |     40 x 40     |     148 x 205     |      Y       |          1,048,576 |               |
| epix2                      |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| epix2pro42mm               |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| epix2pro47mm               |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| epix2pro47mmsystem7preview |     N     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| epix2pro51mm               |     Y     |     60 x 60     |     454 x 454     |      Y       |            786,432 |        65,536 |
| etrextouch                 |     Y     |     33 x 38     |     400 x 240     |      Y       |          2,359,296 |               |
| fenix3                     |     N     |     40 x 40     |     218 x 218     |      N       |             65,536 |               |
| fenix3_hr                  |     N     |     40 x 40     |     218 x 218     |      N       |             65,536 |               |
| fenix5                     |     Y     |     40 x 40     |     240 x 240     |      N       |            131,072 |               |
| fenix5plus                 |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| fenix5s                    |     Y     |     36 x 36     |     218 x 218     |      N       |            131,072 |               |
| fenix5splus                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| fenix5x                    |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| fenix5xplus                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |               |
| fenix6                     |     Y     |     40 x 40     |     260 x 260     |      N       |            131,072 |        32,768 |
| fenix6pro                  |     Y     |     40 x 40     |     260 x 260     |      N       |          1,310,720 |        32,768 |
| fenix6s                    |     Y     |     40 x 40     |     240 x 240     |      N       |            131,072 |        32,768 |
| fenix6spro                 |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| fenix6xpro                 |     Y     |     40 x 40     |     280 x 280     |      N       |          1,310,720 |        32,768 |
| fenix7                     |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fenix7pro                  |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fenix7pronowifi            |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fenix7s                    |     Y     |     40 x 40     |     240 x 240     |      Y       |            786,432 |        65,536 |
| fenix7spro                 |     Y     |     40 x 40     |     240 x 240     |      Y       |            786,432 |        65,536 |
| fenix7x                    |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| fenix7xpro                 |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| fenix7xpronowifi           |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| fenix843mm                 |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| fenix847mm                 |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fenix8pro47mm              |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fenix8solar47mm            |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fenix8solar51mm            |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| fenix943mm                 |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| fenix947mm                 |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fenix9pro43mm              |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| fenix9pro47mm              |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fenix9pro51mm              |     Y     |     65 x 65     |     466 x 466     |      Y       |            786,432 |        65,536 |
| fenix9prosolar47mm         |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fenix9prosolar51mm         |     Y     |     40 x 40     |     280 x 280     |      Y       |            786,432 |        65,536 |
| fenixchronos               |     Y     |     36 x 36     |     218 x 218     |      N       |            131,072 |               |
| fenixe                     |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| fr165                      |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr165m                     |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr170                      |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr170m                     |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr230                      |     N     |     40 x 40     |     180 x 215     |      N       |             65,536 |               |
| fr235                      |     N     |     40 x 40     |     180 x 215     |      N       |             65,536 |               |
| fr245                      |     Y     |     40 x 40     |     240 x 240     |      N       |            131,072 |        32,768 |
| fr245m                     |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| fr255                      |     Y     |     40 x 40     |     260 x 260     |      N       |            524,288 |        65,536 |
| fr255m                     |     Y     |     40 x 40     |     260 x 260     |      N       |            786,432 |        65,536 |
| fr255s                     |     Y     |     40 x 40     |     218 x 218     |      N       |            524,288 |        65,536 |
| fr255sm                    |     Y     |     40 x 40     |     218 x 218     |      N       |            786,432 |        65,536 |
| fr265                      |     Y     |     60 x 60     |     416 x 416     |      Y       |            786,432 |        65,536 |
| fr265s                     |     Y     |     60 x 60     |     360 x 360     |      Y       |            786,432 |        65,536 |
| fr45                       |     N     |     65 x 65     |     208 x 208     |      N       |                    |               |
| fr55                       |     Y     |     35 x 35     |     208 x 208     |      N       |            131,072 |        32,768 |
| fr57042mm                  |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr57047mm                  |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fr630                      |     N     |     40 x 40     |     180 x 215     |      Y       |             65,536 |               |
| fr645                      |     Y     |     40 x 40     |     240 x 240     |      N       |            131,072 |               |
| fr645m                     |     Y     |     40 x 40     |     240 x 240     |      N       |          1,048,576 |               |
| fr70                       |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| fr735xt                    |     N     |     40 x 40     |     180 x 215     |      N       |            131,072 |               |
| fr745                      |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| fr920xt                    |     N     |     65 x 65     |     148 x 205     |      N       |             65,536 |               |
| fr935                      |     Y     |     40 x 40     |     240 x 240     |      N       |            131,072 |               |
| fr945                      |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| fr945lte                   |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| fr955                      |     Y     |     40 x 40     |     260 x 260     |      Y       |            786,432 |        65,536 |
| fr965                      |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| fr970                      |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| garminswim2                |     N     |     65 x 65     |     208 x 208     |      N       |                    |               |
| gpsmap66                   |     Y     |     33 x 38     |     400 x 240     |      N       |          2,359,296 |               |
| gpsmap67                   |     Y     |     33 x 38     |     400 x 240     |      N       |          2,359,296 |               |
| gpsmap86                   |     N     |     33 x 38     |     400 x 240     |      N       |          2,359,296 |               |
| gpsmaph1                   |     Y     |     32 x 32     |     470 x 282     |      Y       |          2,359,296 |               |
| instinct2                  |     Y     |     62 x 62     |     176 x 176     |      N       |             98,304 |        32,768 |
| instinct2s                 |     Y     |     54 x 54     |     156 x 163     |      N       |             98,304 |        32,768 |
| instinct2x                 |     Y     |     62 x 62     |     176 x 176     |      N       |             98,304 |        32,768 |
| instinct3amoled45mm        |     Y     |     60 x 60     |     390 x 390     |      N       |            786,432 |        65,536 |
| instinct3amoled50mm        |     Y     |     60 x 60     |     416 x 416     |      N       |            786,432 |        65,536 |
| instinct3solar45mm         |     Y     |     62 x 62     |     176 x 176     |      N       |            131,072 |        32,768 |
| instinctcrossover          |     Y     |     26 x 26     |     176 x 176     |      N       |             98,304 |        32,768 |
| instinctcrossoveramoled    |     Y     |     38 x 38     |     390 x 390     |      N       |            786,432 |        65,536 |
| instincte40mm              |     Y     |     52 x 52     |     166 x 166     |      N       |            131,072 |        32,768 |
| instincte45mm              |     Y     |     62 x 62     |     176 x 176     |      N       |            131,072 |        32,768 |
| legacyherocaptainmarvel    |     Y     |     30 x 30     |     218 x 218     |      Y       |          1,048,576 |               |
| legacyherofirstavenger     |     Y     |     35 x 35     |     260 x 260     |      Y       |          1,048,576 |               |
| legacysagadarthvader       |     Y     |     35 x 35     |     260 x 260     |      Y       |          1,048,576 |               |
| legacysagarey              |     Y     |     30 x 30     |     218 x 218     |      Y       |          1,048,576 |               |
| marq2                      |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| marq2aviator               |     Y     |     60 x 60     |     390 x 390     |      Y       |            786,432 |        65,536 |
| marq3                      |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| marqadventurer             |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqathlete                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqaviator                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqcaptain                |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqcommander              |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqdriver                 |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqexpedition             |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| marqgolfer                 |     Y     |     40 x 40     |     240 x 240     |      N       |          1,310,720 |        32,768 |
| montana7xx                 |     Y     |     60 x 60     |     800 x 480     |      Y       |          2,359,296 |               |
| oregon7xx                  |     N     |     54 x 54     |     400 x 240     |      Y       |          2,359,296 |               |
| rino7xx                    |     N     |     54 x 54     |     400 x 240     |      Y       |          2,359,296 |               |
| system8preview             |     N     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| venu                       |     Y     |     60 x 60     |     390 x 390     |      Y       |          1,048,576 |               |
| venu2                      |     Y     |     70 x 70     |     416 x 416     |      Y       |            786,432 |        65,536 |
| venu2plus                  |     Y     |     70 x 70     |     416 x 416     |      Y       |            786,432 |        65,536 |
| venu2s                     |     Y     |     61 x 61     |     360 x 360     |      Y       |            786,432 |        65,536 |
| venu3                      |     Y     |     70 x 70     |     454 x 454     |      Y       |            786,432 |        65,536 |
| venu3s                     |     Y     |     70 x 70     |     390 x 390     |      Y       |            786,432 |        65,536 |
| venu441mm                  |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| venu445mm                  |     Y     |     65 x 65     |     454 x 454     |      Y       |            786,432 |        65,536 |
| venud                      |     Y     |     60 x 60     |     390 x 390     |      Y       |          1,048,576 |               |
| venusq                     |     Y     |     36 x 36     |     240 x 240     |      Y       |            131,072 |               |
| venusq2                    |     Y     |     40 x 40     |     360 x 320     |      Y       |            786,432 |        65,536 |
| venusq2m                   |     Y     |     40 x 40     |     360 x 320     |      Y       |            786,432 |        65,536 |
| venusqm                    |     Y     |     36 x 36     |     240 x 240     |      Y       |          1,048,576 |               |
| venux1                     |     Y     |     65 x 65     |     486 x 448     |      Y       |            786,432 |        65,536 |
| vivoactive                 |     N     |     43 x 61     |     148 x 205     |      Y       |             65,536 |               |
| vivoactive3                |     Y     |     33 x 40     |     240 x 240     |      Y       |            131,072 |               |
| vivoactive3d               |     N     |     33 x 40     |     240 x 240     |      Y       |            131,072 |               |
| vivoactive3m               |     Y     |     33 x 40     |     240 x 240     |      Y       |          1,048,576 |               |
| vivoactive3mlte            |     Y     |     33 x 40     |     240 x 240     |      Y       |          1,048,576 |               |
| vivoactive4                |     Y     |     35 x 35     |     260 x 260     |      Y       |          1,048,576 |               |
| vivoactive4s               |     Y     |     30 x 30     |     218 x 218     |      Y       |          1,048,576 |               |
| vivoactive5                |     Y     |     56 x 56     |     390 x 390     |      Y       |            786,432 |        65,536 |
| vivoactive6                |     Y     |     54 x 54     |     390 x 390     |      Y       |            786,432 |        65,536 |
| vivoactive_hr              |     N     |     33 x 40     |     205 x 148     |      Y       |            131,072 |               |
| vivolife                   |     N     |     33 x 40     |     240 x 240     |      Y       |                    |               |

## Credits

With thanks to [@fastiuk](https://github.com/fastiuk) for contributions that have reduced the code footprint so the Instinct devices are less strained.
