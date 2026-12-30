//-----------------------------------------------------------------------------------
//
// Distributed under MIT Licence
//   See https://github.com/house-of-abbey/GarminHomeAssistant/blob/main/LICENSE
//
//-----------------------------------------------------------------------------------
//
// GarminHomeAssistant is a Garmin IQ application written in Monkey C for controlling
// your Home Assistant.
//
// The source code is provided at:
//    https://github.com/house-of-abbey/GarminHomeAssistant
//
// The list of contributors can be found at:
//    https://github.com/house-of-abbey/GarminHomeAssistant/graphs/contributors?all=1
//
//-----------------------------------------------------------------------------------

using Toybox.Lang;
using Toybox.Test;

(:test, :smallGlance)
function testGlanceBarAcceptsRenderedNumbers(logger as Test.Logger) as Lang.Boolean {
    Test.assertEqual(HomeAssistantGlanceView.toPercent(85), 85.0);
    Test.assertEqual(HomeAssistantGlanceView.toPercent(40.5), 40.5);
    Test.assertEqual(HomeAssistantGlanceView.toPercent("40.5"), 40.5);
    return true;
}

(:test, :smallGlance)
function testGlanceBarIsLimited(logger as Test.Logger) as Lang.Boolean {
    Test.assertEqual(HomeAssistantGlanceView.toPercent(-5), 0.0);
    Test.assertEqual(HomeAssistantGlanceView.toPercent(250), 100.0);
    return true;
}

(:test, :smallGlance)
function testGlanceBarIgnoresOtherValues(logger as Test.Logger) as Lang.Boolean {
    Test.assert(HomeAssistantGlanceView.toPercent(null) == null);
    Test.assert(HomeAssistantGlanceView.toPercent("") == null);
    Test.assert(HomeAssistantGlanceView.toPercent("unavailable") == null);
    Test.assert(HomeAssistantGlanceView.toPercent(true) == null);
    Test.assert(HomeAssistantGlanceView.toPercent({ "error" => "TemplateSyntaxError" }) == null);
    return true;
}

(:test, :smallGlance)
function testGlanceTextFormats(logger as Test.Logger) as Lang.Boolean {
    Test.assertEqual(HomeAssistantGlanceView.fitText("Grid OK", 160, 30), "Grid OK");
    Test.assertEqual(HomeAssistantGlanceView.fitText(85, 160, 30), "85");
    Test.assertEqual(HomeAssistantGlanceView.fitText(21.5, 160, 30), "21.5");
    Test.assertEqual(HomeAssistantGlanceView.fitText(null, 160, 30), "");
    Test.assertEqual(HomeAssistantGlanceView.fitText({ "error" => "Error" }, 160, 30), "Error");
    return true;
}
