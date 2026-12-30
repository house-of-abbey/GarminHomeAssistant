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

using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.Test;

(:test)
function testMenuChecksumIgnoresKeyOrder(logger as Test.Logger) as Lang.Boolean {
    var a = { "title" => "Home", "items" => [{ "name" => "Lamp", "type" => "toggle" }] };
    var b = { "items" => [{ "type" => "toggle", "name" => "Lamp" }], "title" => "Home" };
    Test.assertEqual(HomeAssistantMenuUpdater.checksum(a), HomeAssistantMenuUpdater.checksum(b));
    return true;
}

(:test)
function testMenuChecksumDependsOnContentOnly(logger as Test.Logger) as Lang.Boolean {
    Test.assertEqual(HomeAssistantMenuUpdater.checksum(5.5d), HomeAssistantMenuUpdater.checksum(5.5d));
    Test.assertEqual(HomeAssistantMenuUpdater.checksum(5000000000l), HomeAssistantMenuUpdater.checksum(5000000000l));
    // A fixed value, as the checksum must be the same each time the application starts
    Test.assertEqual(HomeAssistantMenuUpdater.checksum({}), 2);
    return true;
}

(:test)
function testMenuChecksumDetectsChanges(logger as Test.Logger) as Lang.Boolean {
    var menus = [
        {},
        { "items" => [] },
        { "items" => null },
        { "items" => ["a", "b"] },
        { "items" => ["b", "a"] },
        { "items" => ["a", "b", null] },
        { "items" => [["a"], "b"] },
        { "exit" => true, "pin" => false },
        { "exit" => false, "pin" => true },
        { "exit" => true, "pin" => null },
        { "exit" => true },
        { "min" => 5 },
        { "min" => 5.5 },
        { "min" => "5" },
        { "max" => 5 },
        { "min" => 5, "max" => 6 },
        { "min" => 6, "max" => 5 }
    ];
    for (var i = 0; i < menus.size(); i++) {
        for (var j = 0; j < i; j++) {
            Test.assertMessage(
                HomeAssistantMenuUpdater.checksum(menus[i]) != HomeAssistantMenuUpdater.checksum(menus[j]),
                "Same checksum for " + menus[i] + " and " + menus[j]
            );
        }
    }
    return true;
}

(:test)
function testMenuStorageSize(logger as Test.Logger) as Lang.Boolean {
    Test.assertEqual(HomeAssistantMenuUpdater.storageSize("12345"), 9);
    // Two bytes for each of the Cyrillic letters
    Test.assertEqual(HomeAssistantMenuUpdater.storageSize("Лампа"), 14);
    Test.assertEqual(HomeAssistantMenuUpdater.storageSize(""), 4);
    Test.assertEqual(HomeAssistantMenuUpdater.storageSize({ "items" => ["12345", 1, null] }), 4 + 9 + 4 + 9 + 4 + 4);
    return true;
}

(:test)
function testMenuCheckStoresOnlyNewMenu(logger as Test.Logger) as Lang.Boolean {
    var updater = new HomeAssistantMenuUpdater(new StatusRecordingApp(), new HomeAssistantView({ "title" => "", "items" => [] }, null));
    var older   = { "title" => "Older", "items" => [] };
    var newer   = { "title" => "Newer", "items" => [], "glance" => { "type" => "status" } };
    Storage.setValue(HomeAssistantApp.scStorageKeyMenu, older);
    Storage.setValue(HomeAssistantApp.scStorageKeyMenuSum, HomeAssistantMenuUpdater.checksum(older));

    updater.onReturnCheckMenuConfig(200, newer);
    Test.assertEqual((Storage.getValue(HomeAssistantApp.scStorageKeyMenu) as Lang.Dictionary)["title"], "Newer");
    Test.assertEqual(Storage.getValue(HomeAssistantApp.scStorageKeyMenuSum), HomeAssistantMenuUpdater.checksum(newer));
    Test.assertEqual((Storage.getValue(HomeAssistantApp.scStorageKeyGlance) as Lang.Dictionary)["type"], "status");

    // Same checksum, so the menu in the cache must be left alone
    Storage.setValue(HomeAssistantApp.scStorageKeyMenu, older);
    updater.onReturnCheckMenuConfig(200, newer);
    Test.assertEqual((Storage.getValue(HomeAssistantApp.scStorageKeyMenu) as Lang.Dictionary)["title"], "Older");

    Storage.deleteValue(HomeAssistantApp.scStorageKeyMenu);
    Storage.deleteValue(HomeAssistantApp.scStorageKeyMenuSum);
    Storage.deleteValue(HomeAssistantApp.scStorageKeyGlance);
    return true;
}
