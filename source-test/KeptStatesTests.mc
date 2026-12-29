// Distributed under MIT Licence.
// See https://github.com/house-of-abbey/GarminHomeAssistant/blob/main/LICENSE

using Toybox.Application.Properties;
using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.Test;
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
    static function reset() as Void {
        HomeAssistantMenuUpdater.forgetStates();
        Properties.setValue("cache_config", true);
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
    KeptStatesMenu.reset();
    Test.assert(!"5 C".equals(new KeptStatesMenu("{{ outside }}").top()));
    var used = KeptStatesMenu.use("{{ outside }}");
    Test.assertEqual(used.top(), "5 C");
    Test.assertEqual(used.sub(), "21 C");

    var next = new KeptStatesMenu("{{ outside }}");
    Test.assertEqual(next.top(), "5 C");
    next.mUpdater.startUpdates();
    Test.assertEqual(next.sub(), "21 C");

    HomeAssistantMenuUpdater.forgetStates();
    Test.assert(Storage.getValue(HomeAssistantApp.scStorageKeyStates) == null);
    return true;
}

(:test, :keptStates)
function testMenuStatesAreForTheSameTemplates(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset();
    KeptStatesMenu.use("{{ outside }}");
    Test.assert(!"5 C".equals(new KeptStatesMenu("{{ garden }}").top()));
    return true;
}

(:test, :keptStates)
function testMenuStatesAreNotKeptAfterAction(logger as Test.Logger) as Lang.Boolean {
    KeptStatesMenu.reset();
    var used = KeptStatesMenu.use("{{ outside }}");
    used.mUpdater.forceStatusUpdates();
    used.mUpdater.keepStates();
    Test.assert(!"5 C".equals(new KeptStatesMenu("{{ outside }}").top()));

    // An action before the templates have been collected
    new KeptStatesMenu("{{ outside }}").mUpdater.forceStatusUpdates();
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
