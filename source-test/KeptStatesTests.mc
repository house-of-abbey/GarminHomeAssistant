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

using Toybox.Application.Properties;
using Toybox.Application.Storage;
using Toybox.Background;
using Toybox.Lang;
using Toybox.Test;
using Toybox.Time;
using Toybox.WatchUi;

//! A menu with an item at the top level and one in a submenu, as after the start of the application.
(:test, :keptStates)
class KeptStatesMenu {
    var mView    as HomeAssistantView;
    var mUpdater as HomeAssistantMenuUpdater;

    function initialize(template as Lang.String) {
        mView    = new HomeAssistantView({ "title" => "Home", "items" => [
            { "name" => "Rooms", "type" => "group", "title" => "Rooms", "items" => [
                { "name" => "Inside", "type" => "info", "content" => "{{ inside }}" }
            ] },
            { "name" => "Outside", "type" => "info", "content" => template }
        ] }, null);
        mUpdater = new HomeAssistantMenuUpdater(new StatusRecordingApp(), mView);
        mUpdater.restoreStates();
    }

    //! Start with nothing kept.
    static function reset(refreshRate as Lang.Number) as Void {
        HomeAssistantMenuUpdater.forgetStates();
        Properties.setValue("cache_config", true);
        Properties.setValue("menu_refresh_rate", refreshRate);
        Settings.update();
    }

    //! Display and keep the states of a menu, as when the application is used and exits.
    static function use(template as Lang.String) as KeptStatesMenu {
        var menu = new KeptStatesMenu(template);
        menu.mUpdater.startUpdates();
        menu.mUpdater.onReturnUpdateMenuItems(200, { "0" => "5 C", "1" => "21 C" });
        menu.mUpdater.keepStates();
        return menu;
    }

    //! The displayed state at the top level
    function top() as Lang.String? {
        return (mView.getItem(1) as WatchUi.MenuItem).getSubLabel() as Lang.String?;
    }

    //! The displayed state in the submenu, which only is there after the first request
    function sub() as Lang.String? {
        return (mView.getGroups()[0].getMenuView().getItem(0) as WatchUi.MenuItem).getSubLabel() as Lang.String?;
    }
}

(:test, :keptStates)
function testMenuStartsWithKeptStates(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset(0);
    Test.assert(!"5 C".equals(new KeptStatesMenu("{{ outside }}").top()));
    var used = KeptStatesMenu.use("{{ outside }}");
    Test.assertEqual(used.top(), "5 C");
    Test.assertEqual(used.sub(), "21 C");

    var next = new KeptStatesMenu("{{ outside }}");
    Test.assertEqual(next.top(), "5 C");
    next.mUpdater.startUpdates();
    Test.assertEqual(next.sub(), "21 C");
    // Nothing for the background service, as that is turned off
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyTemplates) == null);
    return true;
}

(:test, :keptStates)
function testMenuStatesAreForTheSameTemplates(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset(0);
    KeptStatesMenu.use("{{ outside }}");
    Test.assert(!"5 C".equals(new KeptStatesMenu("{{ garden }}").top()));
    return true;
}

(:test, :keptStates)
function testMenuStatesAreNotKeptAfterAction(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset(60);
    var used = KeptStatesMenu.use("{{ outside }}");
    Storage.setValue(HomeAssistantApp.scStorageKeyStates + 0, [Time.now().value() - 1, { "0" => "6 C" }]);
    used.mUpdater.forceStatusUpdates();
    used.mUpdater.keepStates();
    var top = new KeptStatesMenu("{{ outside }}").top();
    Test.assert(!"5 C".equals(top) && !"6 C".equals(top));

    // An action before the templates have been collected
    new KeptStatesMenu("{{ outside }}").mUpdater.forceStatusUpdates();
    return true;
}

(:test, :keptStates)
function testMenuStatesFromBackgroundService(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset(60);
    KeptStatesMenu.use("{{ outside }}");
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyTemplates) != null);
    var part = Storage.getValue(HomeAssistantApp.scStorageKeyTemplates + 0) as Lang.Dictionary;
    Test.assertEqual((part["0"] as Lang.Dictionary)["template"], "{{ outside }}");
    Test.assertEqual((part["1"] as Lang.Dictionary)["template"], "{{ inside }}");

    // Only one of the states has been refreshed
    Storage.setValue(HomeAssistantApp.scStorageKeyStates + 0, [Time.now().value() + 1, { "0" => "6 C" }]);
    var next = new KeptStatesMenu("{{ outside }}");
    Test.assertEqual(next.top(), "6 C");
    next.mUpdater.startUpdates();
    Test.assertEqual(next.sub(), "21 C");

    // Older than those of the application
    Storage.setValue(HomeAssistantApp.scStorageKeyStates + 0, [Time.now().value() - 60, { "0" => "7 C" }]);
    Test.assertEqual(new KeptStatesMenu("{{ outside }}").top(), "5 C");

    HomeAssistantMenuUpdater.forgetStates();
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyStates) == null);
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyStates + 0) == null);
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyTemplates) == null);
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyTemplates + 0) == null);
    return true;
}

(:test)
function testGlanceStartsWithPreviousTexts(logger as Test.Logger) as Lang.Boolean {
    Storage.deleteValue(HomeAssistantApp.scStorageKeyTexts);
    var texts = new HomeAssistantGlanceTexts();
    Test.assert(texts.get() == null);
    texts.set({ "content" => "Grid OK" });
    Test.assertEqual((texts.get() as Lang.Dictionary)["content"], "Grid OK");
    Test.assertEqual((new HomeAssistantGlanceTexts().get() as Lang.Dictionary)["content"], "Grid OK");
    Storage.deleteValue(HomeAssistantApp.scStorageKeyTexts);
    return true;
}

(:test, :keptStates)
function testGlanceIsOnlyRefreshedWhenDisplayed(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset(0);
    Properties.setValue("glance_refresh_rate", 30);
    Storage.deleteValue("glance_refresh_rate"); // The time of the last refresh
    Storage.setValue(HomeAssistantApp.scStorageKeyGlance, { "type" => "info", "content" => "{{ grid }}" });
    Storage.deleteValue(HomeAssistantApp.scStorageKeyTexts);
    Test.assert(new BackgroundServiceDelegate().refreshRequest() == null);

    Storage.setValue(HomeAssistantApp.scStorageKeyTexts, { "content" => "Grid OK" });
    // The menu must be cached
    Properties.setValue("cache_config", false);
    Test.assert(new BackgroundServiceDelegate().refreshRequest() == null);
    Properties.setValue("cache_config", true);

    var request = new BackgroundServiceDelegate().refreshRequest() as Lang.Array;
    Test.assertEqual(request[0], "render_template");
    Test.assertEqual(((request[1] as Lang.Dictionary)["content"] as Lang.Dictionary)["template"], "{{ grid }}");
    // Not again before the interval has passed
    Test.assert(new BackgroundServiceDelegate().refreshRequest() == null);

    Properties.setValue("glance_refresh_rate", 0);
    Storage.deleteValue("glance_refresh_rate");
    Storage.deleteValue(HomeAssistantApp.scStorageKeyGlance);
    Storage.deleteValue(HomeAssistantApp.scStorageKeyTexts);
    return true;
}

(:test)
class RegisteredInterval {
    //! The interval registered for these settings in minutes, or 0 for none.
    static function get(isSensorsEnabled as Lang.Boolean, glanceRate as Lang.Number, menuRate as Lang.Number, isCached as Lang.Boolean) as Lang.Number {
        Properties.setValue("enable_battery_level", isSensorsEnabled);
        Properties.setValue("battery_level_refresh_rate", 15);
        Properties.setValue("glance_refresh_rate", glanceRate);
        Properties.setValue("menu_refresh_rate", menuRate);
        Properties.setValue("cache_config", isCached);
        Settings.update();
        new WebhookManager().registerBackgroundEvents();
        var registered = Background.getTemporalEventRegisteredTime() as Time.Duration?;
        return (registered == null) ? 0 : registered.value() / 60;
    }
}

(:test)
function testBackgroundInterval(logger as Test.Logger) as Lang.Boolean {
    var hasRefresh = HomeAssistantMenuUpdater has :forgetStates;
    Test.assertEqual(RegisteredInterval.get(false, 0, 0, true), 0);
    Test.assertEqual(RegisteredInterval.get(false, 30, 60, true), hasRefresh ? 30 : 0);
    Test.assertEqual(RegisteredInterval.get(false, 60, 30, true), hasRefresh ? 30 : 0);
    Test.assertEqual(RegisteredInterval.get(false, 0, 60, true), hasRefresh ? 60 : 0);
    Test.assertEqual(RegisteredInterval.get(false, 60, 30, false), 0);                   // The menu must be cached
    Test.assertEqual(RegisteredInterval.get(false, 1, 0, true), hasRefresh ? 5 : 0);     // The minimum
    Test.assertEqual(Properties.getValue("glance_refresh_rate"), 5);                     // Displayed in the settings too
    Test.assertEqual(Properties.getValue("menu_refresh_rate"), 0);                       // Still off
    RegisteredInterval.get(true, 4, 1, false);                                           // Also when they are not used
    Test.assertEqual(Properties.getValue("glance_refresh_rate"), 5);
    Test.assertEqual(Properties.getValue("menu_refresh_rate"), 5);
    Test.assertEqual(RegisteredInterval.get(true, 30, 60, true), 15);                    // The reports go first
    Test.assertEqual(RegisteredInterval.get(false, 0, 0, true), 0);
    return true;
}
