# Guidelines for code Contributions

We are grateful for a number of significant [contributions](https://github.com/house-of-abbey/GarminHomeAssistant/graphs/contributors?all=1) made by users of the application. Thank you for making the application better.

## Principles

1. We are trying to keep the application working on older devices with 98k working memory such as the `instinct2*`. This means we watch the application memory demand, see [Devices.md](Devices.md).
2. We _prefer_ stock widgets over custom widgets because:
   - The code is already written and does not need to be maintained or supported, e.g. when new devices are released by Garmin.
   - The look and feel is as design by Garmin for that device.
   - The code footprint is kept in check.

There are exceptions to the use of custom widgets. E.g. for the Light controller and the PIN entry.

1. There is no stock widget equivalent.
2. Increasingly, these are conditionally compiled into the application only for those devices that can use them. This tends to mean for newer devices and hence not the older or smaller `instinct2*` devices.

## Coding Standards

These are pretty loose and subject to improvement when we see contributers doing things differently and better. We ask that contributers:

- Do their best to follow the existing style. We'll try to avoid being petty in code review and prefer to quietly amend the style after merging in order to gain the new feature or bug fix which is more important to us than style.
- **Use English.** We mean English from natives of England, not natives of the USA. E.g. "colour" not "color". See [Differences in British and American Spelling](https://www.oxfordinternationalenglish.com/differences-in-british-and-american-spelling/).

- Use Doc strings now supported by the [Connect IQ SDK since version 3.2](https://forums.garmin.com/developer/connect-iq/b/news-announcements/posts/connect-iq-3-2-now-available). They are similar to [javadoc](https://www.oracle.com/java/technologies/javase/javadoc-tool.html) and [doxygen](https://www.doxygen.nl/), but there's no actual definitions of what is supported.
- Watch the memory footprint their additions make to the `instinct2*` devices. Conditional compilation does help here, but its not a panacea and can be awkward to implement correctly.
