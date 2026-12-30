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
using Toybox.Communications;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.StringUtil;
using Toybox.System;
using Toybox.Time;
using Toybox.Timer;
using Toybox.WatchUi;

//! Keeps the menu up to date while the application is open: the state of its items, and optionally the
//! menu configuration in the cache.
//!
//! NB. This is not a part of `HomeAssistantApp` because that class is always loaded for a glance too,
//! where there is no menu and little memory. So do not annotate this class with "(:glance)".
//
class HomeAssistantMenuUpdater {
    //! `Storage.setValue()` fails with an uncatchable "Out Of Memory Error" when the free memory is less
    //! than about 3.2 times the size of the value (measured in the simulator), so leave a margin.
    private static const scStoreMemory = 4;
    //! The most characters of templates for the background service to render at a time.
    (:keptStates)
    private static const scPartLength       as Lang.Number = 600;
    //! The memory used for each template in addition to its characters, as an approximate number of them.
    (:keptStates)
    private static const scTemplateOverhead as Lang.Number = 40;
    //! Only hold on to the states when more memory than this is free, as the next ones are fetched meanwhile.
    (:keptStates)
    private static const scHoldMemory       as Lang.Number = 12288;

    private var mApp            as HomeAssistantApp;
    private var mMenu           as HomeAssistantView;
    private var mHasToast       as Lang.Boolean     = WatchUi has :showToast;
    private var mUpdateTimer    as Timer.Timer      = new Timer.Timer();
    // Array initialised by onReturnFetchMenuConfig()
    private var mItemsToUpdate  as Lang.Array<HomeAssistantToggleMenuItem or HomeAssistantTapMenuItem or HomeAssistantGroupMenuItem or HomeAssistantNumericMenuItem or HomeAssistantSelectMenuItem or HomeAssistantLightMenuItem>?;
    private var mUpdating       as Lang.Boolean     = false; // Don't start a second chain of updates
    private var mTemplates      as Lang.Dictionary? = null;  // Cache of compiled templates
    private var mTemplatesHash  as Lang.Number      = 0;     // Identifies the templates that states are kept for
    private var mTopHash        as Lang.Number      = 0;     // The same for only those of the top level menu
    private var mIsCompiled     as Lang.Boolean     = false; // Including the submenus
    private var mKept           as Lang.Array?      = null;  // The kept states, until all are displayed
    (:keptStates)
    private var mStates         as Lang.Dictionary? = null;  // The latest rendered templates, to be kept
    private var mNotifiedNoBle  as Lang.Boolean     = false;
    private var mIsCacheChecked as Lang.Boolean     = false;
    //! True when an makeWebRequest() has been sent but the response not yet received.
    //! Issue #401 suggests we ned to prevent multiple simultaneous requests, which can happen if the
    //! user taps the menu repeatedly.
    private var mUpdateInFlight as Lang.Boolean     = false;
    //! Register that we need to refresh the menu items after the current update has completed. This is
    //! set when an action has completed since the last update request was sent, so the states may be
    //! out of date.
    private var mRefreshWanted  as Lang.Boolean     = false;

    //! Class Constructor
    //!
    //! @param app  The application object.
    //! @param menu The menu to keep up to date.
    //
    function initialize(app as HomeAssistantApp, menu as HomeAssistantView) {
        mApp  = app;
        mMenu = menu;
    }

    //! Start the periodic menu updates for as long as the application is running.
    //
    function startUpdates() as Void {
        if (!mUpdating) {
            // Start the continuous update process that continues for as long as the application is running.
            mUpdating = true;
            updateMenuItems();
        }
    }

    //! Checksum of the JSON menu, used to see if the menu has been amended but yet to be updated in the
    //! application cache. Comparing checksums avoids holding both the downloaded and the cached menu in
    //! memory, as reading a large menu from the cache may cause an uncatchable "Out Of Memory Error".
    //!
    //! @param value The JSON menu, or any part of it as this function is recursive.
    //!
    //! @return The checksum, which does not depend on the order of the keys in the dictionaries.
    //
    static function checksum(value as Lang.Object?) as Lang.Number {
        var sum = 1;
        if (value instanceof Lang.Dictionary) {
            sum = 2;
            var keys = value.keys();
            for (var i = 0; i < keys.size(); i++) {
                // Multiply in order to notice two keys swapping their values.
                sum += keys[i].hashCode() * checksum(value[keys[i]]);
            }
        } else if (value instanceof Lang.Array) {
            sum = 3;
            for (var i = 0; i < value.size(); i++) {
                sum = 31 * sum + checksum(value[i]);
            }
        } else if (value != null) {
            // Only the hash code of a string depends on nothing but its content, e.g. that of a `Lang.Double` does not.
            sum = 31 * value.toString().hashCode() + (value instanceof Lang.String ? 5 : 7);
        }
        return sum;
    }

    //! Estimate the size of the JSON menu in storage.
    //!
    //! @param value The JSON menu, or any part of it as this function is recursive.
    //!
    //! @return The approximate size in bytes.
    //
    static function storageSize(value as Lang.Object?) as Lang.Number {
        var size = 4; // Type and length
        if (value instanceof Lang.Dictionary) {
            var keys = value.keys();
            for (var i = 0; i < keys.size(); i++) {
                size += storageSize(keys[i]) + storageSize(value[keys[i]]);
            }
        } else if (value instanceof Lang.Array) {
            for (var i = 0; i < value.size(); i++) {
                size += storageSize(value[i]);
            }
        } else if (value instanceof Lang.String) {
            // The size in bytes, as a character may take more than one.
            size += StringUtil.convertEncodedString(value, {
                :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
                :toRepresentation   => StringUtil.REPRESENTATION_BYTE_ARRAY
            }).size();
        }
        return size;
    }

    //! Takes the actions required to disable the check for an updated menu and notify the user.
    //
    function disableMenuCheck() as Void {
        // As we're out of memory, pretend we've checked and don't try again.
        mIsCacheChecked = true;
        // Prevent the menu check happening in future.
        Settings.unsetMenuCheck();
        // Tell the user
        var toast = WatchUi.loadResource($.Rez.Strings.MenuCheckDisabled) as Lang.String;
        if (mHasToast) {
            WatchUi.showToast(toast, null);
        } else {
            new Alert({
                :timeout => Globals.scAlertTimeoutMs,
                :font    => Graphics.FONT_MEDIUM,
                :text    => toast,
                :fgcolor => Graphics.COLOR_WHITE,
                :bgcolor => Graphics.COLOR_BLACK
            }).pushView(WatchUi.SLIDE_IMMEDIATE);
        }
    }

    //! Callback function for the menu check GET request.
    //!
    //! @param responseCode Response code.
    //! @param data         Response data.
    //
    function onReturnCheckMenuConfig(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary
    ) as Void {
        // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: " + responseCode);
        // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Data: " + data);

        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: BLE_HOST_TIMEOUT or BLE_CONNECTION_UNAVAILABLE, Bluetooth connection severed.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                break;

            case Communications.BLE_QUEUE_FULL:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: BLE_QUEUE_FULL, API calls too rapid.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
                break;

            case Communications.NETWORK_REQUEST_TIMED_OUT:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: NETWORK_REQUEST_TIMED_OUT, check Internet connection.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
                break;

            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: INVALID_HTTP_BODY_IN_NETWORK_RESPONSE, check JSON is returned.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                break;

            case Communications.NETWORK_RESPONSE_OUT_OF_MEMORY:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: NETWORK_RESPONSE_OUT_OF_MEMORY, are we going too fast?");
                disableMenuCheck();
                var myTimer = new Timer.Timer();
                myTimer.start(method(:updateMenuItems), Globals.scApiBackoffMs, false);
                break;

            case Communications.SECURE_CONNECTION_REQUIRED:
                // System.println("HomeAssistantMenuUpdater onReturnFetchMenuConfig() Response Code: SECURE_CONNECTION_REQUIRED, check API URL setting.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoHTTPS) as Lang.String);
                }
                break;

            case 404:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: 404, page not found. Check API URL setting.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiUrlNotFound) as Lang.String);
                break;

            case 400:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() Response Code: 400, bad request. Template error.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.TemplateError) as Lang.String);
                break;

            case 200:
                if (data != null) {
                    // 'cached' will be null if caching has just been enabled, but not yet cached locally, or if
                    // the menu was cached by a version of the application without the checksum.
                    var cached = Storage.getValue(HomeAssistantApp.scStorageKeyMenuSum) as Lang.Number?;
                    var sum    = checksum(data);
                    if (cached == null || cached != sum) {
                        // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig() New menu found.");
                        if (System.getSystemStats().freeMemory > scStoreMemory * storageSize(data)) {
                            Storage.setValue(HomeAssistantApp.scStorageKeyMenu, data as Lang.Dictionary);
                            Storage.setValue(HomeAssistantApp.scStorageKeyMenuSum, sum);
                            // Store the smaller glance section of the menu separately so the Glance view can retrieve it within memory limits.
                            var glance = (data as Lang.Dictionary)["glance"];
                            if (glance != null) {
                                Storage.setValue(HomeAssistantApp.scStorageKeyGlance, glance as Lang.Dictionary);
                            }
                        } else {
                            // Insufficient memory to store the new menu now, so fetch it on the next start of the
                            // application, when there is no other menu in memory.
                            Storage.deleteValue(HomeAssistantApp.scStorageKeyMenu);
                        }
                        if (cached != null) {
                            // Notify the the user we have just got a newer menu file
                            var toast = WatchUi.loadResource($.Rez.Strings.MenuUpdated) as Lang.String;
                            if (mHasToast) {
                                WatchUi.showToast(toast, null);
                            } else {
                                new Alert({
                                    :timeout => Globals.scAlertTimeoutMs,
                                    :font    => Graphics.FONT_MEDIUM,
                                    :text    => toast,
                                    :fgcolor => Graphics.COLOR_WHITE,
                                    :bgcolor => Graphics.COLOR_BLACK
                                }).pushView(WatchUi.SLIDE_IMMEDIATE);
                            }
                        }
                    }
                    // Prevent checking the cache is up to date again
                    mIsCacheChecked = true;
                    var delay = Settings.getPollDelay();
                    if (delay > 0) {
                        mUpdateTimer.start(method(:updateMenuItems), delay, false);
                    } else {
                        updateMenuItems();
                    }
                }
                break;

            default:
                // System.println("HomeAssistantMenuUpdater onReturnCheckMenuConfig(): Unhandled HTTP response code = " + responseCode);
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.UnhandledHttpErr) as Lang.String + responseCode);
        }
    }

    //! Callback function for each menu update GET request.
    //!
    //! @param responseCode Response code.
    //! @param data         Response data.
    //
    function onReturnUpdateMenuItems(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary
    ) as Void {
        // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: " + responseCode);
        // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Data: " + data);

        mUpdateInFlight = false;
        if (mRefreshWanted) {
            mRefreshWanted = false;
            if (responseCode == 200) {
                // An action has completed since this request was sent, so its state may be out of date.
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() mRefreshWanted");
                updateMenuItems();
                return;
            }
        }
        var status = WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String;
        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: BLE_HOST_TIMEOUT or BLE_CONNECTION_UNAVAILABLE, Bluetooth connection severed.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                break;

            case Communications.BLE_QUEUE_FULL:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: BLE_QUEUE_FULL, API calls too rapid.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
                break;

            case Communications.NETWORK_REQUEST_TIMED_OUT:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: NETWORK_REQUEST_TIMED_OUT, check Internet connection.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
                break;

            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: INVALID_HTTP_BODY_IN_NETWORK_RESPONSE, check JSON is returned.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                break;

            case Communications.NETWORK_RESPONSE_OUT_OF_MEMORY:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: NETWORK_RESPONSE_OUT_OF_MEMORY, are we going too fast?");
                var myTimer = new Timer.Timer();
                myTimer.start(method(:updateMenuItems), Globals.scApiBackoffMs, false);
                // A local memory failure provides no new API-status observation.
                return;

            case 404:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: 404, page not found. Check API URL setting.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiUrlNotFound) as Lang.String);
                break;

            case 400:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems() Response Code: 400, bad request. Template error.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.TemplateError) as Lang.String);
                break;

            case 200:
                status = WatchUi.loadResource($.Rez.Strings.Available) as Lang.String;
                // System.println("mItemsToUpdate: " + mItemsToUpdate);
                if (data == null) {
                    // Simulation and real device behave differently, hence 2nd NoJson error message for "data == null".
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                } else {
                    if (mItemsToUpdate != null) {
                        displayStates(data, 0);
                        if (self has :setStates) {
                            setStates(data);
                        }
                        if (Settings.getMenuCheck() && Settings.getCacheConfig() && !mIsCacheChecked) {
                            // We are caching the menu configuration, so let's fetch it and check if its been updated.
                            var stats   = System.getSystemStats(); // stats.* values in bytes
                            // https://developer.garmin.com/connect-iq/core-topics/debugging/, see "Basic Debugging"
                            // Create a file on the device called /GARMIN/APPS/LOGS/HOMEASSISTANT.TXT in order to log the values here.
                            System.println("Memory: total=" + stats.totalMemory + ", used=" + stats.usedMemory + ", free=" + stats.freeMemory);
                            if (stats.usedMemory > (Globals.scLowMem * stats.totalMemory)) {
                                // Assume insufficient memory
                                disableMenuCheck();
                            } else {
                                // Assume sufficient memory, but the response code might still turn the automatic check off.
                                HomeAssistantMenuLoader.fetchMenuConfigBasic(method(:onReturnCheckMenuConfig));
                            }
                        } else {
                            var delay = Settings.getPollDelay();
                            if (delay > 0) {
                                mUpdateTimer.start(method(:updateMenuItems), delay, false);
                            } else {
                                updateMenuItems();
                            }
                        }
                    }
                }
                break;

            default:
                // System.println("HomeAssistantMenuUpdater onReturnUpdateMenuItems(): Unhandled HTTP response code = " + responseCode);
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.UnhandledHttpErr) as Lang.String + responseCode);
        }
        mApp.setApiStatus(status);
    }

    //! Collect the menu items of the top level menu to update, and the templates to be rendered for them, on
    //! the first call only. They come before those of the submenus so that they can be used without them.
    //
    private function compileTopTemplates() as Void {
        if (mItemsToUpdate == null or mTemplates == null) {
            mItemsToUpdate = [];
            mTemplates     = {};
            addItems(mMenu);
            mTopHash       = mTemplatesHash;
        }
    }

    //! Collect all of the menu items to update and the templates to be rendered for them, on the first call
    //! only. This creates the submenus.
    //
    private function compileTemplates() as Void {
        compileTopTemplates();
        if (!mIsCompiled) {
            mIsCompiled = true;
            var first   = mItemsToUpdate.size();
            addGroups(mMenu);
            if ((self has :isKept) && isKept(mKept, true)) {
                displayStates(mKept[3] as Lang.Dictionary, first);
            }
            mKept = null;
        }
    }

    //! Add the menu items of all submenus, see `compileTemplates()`.
    //!
    //! @param menu The menu with the groups, this function is recursive.
    //
    private function addGroups(menu as HomeAssistantView) as Void {
        var groups = menu.getGroups();
        for (var i = 0; i < groups.size(); i++) {
            var submenu = groups[i].getMenuView();
            addItems(submenu);
            addGroups(submenu);
        }
    }

    //! Add the menu items of one menu, see `compileTemplates()`.
    //!
    //! @param menu The menu.
    //
    private function addItems(menu as HomeAssistantView) as Void {
        var first = mItemsToUpdate.size();
        mItemsToUpdate.addAll(menu.getItemsToUpdate());
        for (var i = first; i < mItemsToUpdate.size(); i++) {
            var item     = mItemsToUpdate[i];
            var template = item.getTemplate();
            if (template != null) {
                addTemplate(i.toString(), template);
            }
            if (item instanceof HomeAssistantToggleMenuItem) {
                addTemplate(i.toString() + "t", (item as HomeAssistantToggleMenuItem).getToggleTemplate());
            }
            if (item instanceof HomeAssistantNumericMenuItem) {
                addTemplate(i.toString() + "n", (item as HomeAssistantNumericMenuItem).getNumericTemplate());
            }
            if (($ has :HomeAssistantSelectMenuItem) && (item instanceof HomeAssistantSelectMenuItem)) {
                var si = item as HomeAssistantSelectMenuItem;
                if ((si has :getSelectTemplate) && (si has :getOptionsTemplate)) {
                    var selTpl = si.getSelectTemplate();
                    if (selTpl != null) {
                        addTemplate(i.toString() + "s", selTpl);
                    }
                    var optTpl = si.getOptionsTemplate();
                    if (optTpl != null) {
                        addTemplate(i.toString() + "o", optTpl);
                    }
                }
            }
            if (($ has :HomeAssistantLightMenuItem) && (item instanceof HomeAssistantLightMenuItem)) {
                var li = item as HomeAssistantLightMenuItem;
                if (li has :getLightTemplate) {
                    addTemplate(i.toString() + "l", li.getLightTemplate());
                }
            }
        }
    }

    //! Add a template to be rendered.
    //!
    //! @param key      The key to return the rendered template with.
    //! @param template The template.
    //
    private function addTemplate(key as Lang.String, template as Lang.String?) as Void {
        mTemplates[key] = { "template" => template };
        mTemplatesHash  = 31 * mTemplatesHash + (key + template).hashCode();
    }

    //! Display the rendered templates in the menu items.
    //!
    //! @param data  The rendered templates, with the same keys as `mTemplates`.
    //! @param first The index of the first menu item to display the state of.
    //
    private function displayStates(data as Lang.Dictionary, first as Lang.Number) as Void {
        for (var i = first; i < mItemsToUpdate.size(); i++) {
            var item  = mItemsToUpdate[i];
            if (item.getTemplate() != null && data.hasKey(i.toString())) {
                item.updateState(data[i.toString()]);
            }
            if (item instanceof HomeAssistantToggleMenuItem && data.hasKey(i.toString() + "t")) {
                (item as HomeAssistantToggleMenuItem).updateToggleState(data[i.toString() + "t"]);
            }
            if (item instanceof HomeAssistantNumericMenuItem) {
               var s = data[i.toString() + "n"];
               if ((s instanceof Lang.Number) or (s instanceof Lang.Float)) {
                   (item as HomeAssistantNumericMenuItem).setValue(s);
               }
            }
            if (($ has :HomeAssistantSelectMenuItem) && (item instanceof HomeAssistantSelectMenuItem)) {
                var si = item as HomeAssistantSelectMenuItem;
                if ((si has :setSelectedValue) && (si has :updateOptions) && (si has :hasManualOptions)) {
                    var sv = data[i.toString() + "s"];
                    if (sv instanceof Lang.String) {
                        si.setSelectedValue(sv);
                    }
                    if (!si.hasManualOptions()) {
                        var so = data[i.toString() + "o"];
                        if (so instanceof Lang.String) {
                            si.updateOptions(so as Lang.String);
                        }
                    }
                }
            }
            if (($ has :HomeAssistantLightMenuItem) && (item instanceof HomeAssistantLightMenuItem)) {
                var li = item as HomeAssistantLightMenuItem;
                if ((li has :updateLight) && data.hasKey(i.toString() + "l")) {
                    li.updateLight(data[i.toString() + "l"]);
                }
            }
        }
    }

    //! Start with the states from when the application was last open, or newer ones from the background service, as it
    //! takes a moment to fetch the present ones. Only do so when they are about to be replaced, as the user cannot tell
    //! they are old. This is for the top level menu, `compileTemplates()` does the submenus.
    //
    (:keptStates)
    function restoreStates() as Void {
        var settings = System.getDeviceSettings();
        if (settings.phoneConnected && settings.connectionAvailable) {
            mKept = Storage.getValue(HomeAssistantApp.scStorageKeyStates) as Lang.Array?;
            if (mKept != null) {
                compileTopTemplates();
                if (isKept(mKept, false)) {
                    addRefreshedStates(mKept[3] as Lang.Dictionary, mKept[2] as Lang.Number);
                    displayStates(mKept[3] as Lang.Dictionary, 0);
                }
            }
        }
    }

    //! Replace states by those the background service has fetched later, which are stored in parts.
    //!
    //! @param states The states to amend.
    //! @param time   When these were stored, in seconds.
    //
    (:keptStates)
    private function addRefreshedStates(states as Lang.Dictionary, time as Lang.Number) as Void {
        var i    = 0;
        var part = Storage.getValue(HomeAssistantApp.scStorageKeyStates + i) as Lang.Array?;
        while (part != null) {
            if ((part[0] as Lang.Number) >= time) {
                var refreshed = part[1] as Lang.Dictionary;
                var keys      = refreshed.keys();
                for (var j = 0; j < keys.size(); j++) {
                    states[keys[j]] = refreshed[keys[j]];
                }
            }
            i++;
            part = Storage.getValue(HomeAssistantApp.scStorageKeyStates + i) as Lang.Array?;
        }
    }

    //! Are the stored states for the same templates as those of the menu? If not, they are of no use as they are by
    //! position in the menu.
    //! NB. Not private, as `has` does not find a private function.
    //!
    //! @param kept  What is stored by `keepStates()`.
    //! @param isAll Compare all templates, or else only those of the top level menu.
    //
    (:keptStates)
    function isKept(kept as Lang.Array?, isAll as Lang.Boolean) as Lang.Boolean {
        return kept != null && (isAll ? mTemplatesHash.equals(kept[1]) : mTopHash.equals(kept[0]));
    }

    //! Remember the latest states for `keepStates()`.
    //! NB. Not private, as `has` does not find a private function.
    //!
    //! @param states The rendered templates, or null if the previous ones must not be used any more.
    //
    (:keptStates)
    function setStates(states as Lang.Dictionary?) as Void {
        if (states == null) {
            // The time also invalidates what the background service has stored.
            Storage.setValue(HomeAssistantApp.scStorageKeyStates, [mTopHash, mTemplatesHash, Time.now().value(), {}] as Lang.Array);
            mStates = null;
        } else {
            mStates = (System.getSystemStats().freeMemory > scHoldMemory) ? states : null;
        }
    }

    //! Keep the latest states for `restoreStates()`, and the templates for the background service. This is for when the
    //! application exits, as the states are fetched too often to store them every time.
    //
    (:keptStates)
    function keepStates() as Void {
        if (
            mStates != null && Settings.getCacheConfig() &&
            store(HomeAssistantApp.scStorageKeyStates, [mTopHash, mTemplatesHash, Time.now().value(), mStates] as Lang.Array) &&
            Settings.getMenuRefreshRate() > 0
        ) {
            keepTemplates();
        }
    }

    //! Store the templates for the background service, which has no menu to get them from. They are in parts to
    //! render one at a time, as that has little memory.
    //
    (:keptStates)
    private function keepTemplates() as Void {
        if (mTemplatesHash.equals(Storage.getValue(HomeAssistantApp.scStorageKeyTemplates))) {
            return;
        }
        forgetTemplates();
        var keys  = mTemplates.keys();
        var part  = {};
        var size  = 0;
        var count = 0;
        for (var i = 0; i < keys.size(); i++) {
            var data     = mTemplates[keys[i]] as Lang.Dictionary;
            var template = data["template"] as Lang.String?;
            var length   = scTemplateOverhead + ((template == null) ? 0 : template.length());
            if (size > 0 && size + length > scPartLength) {
                if (!store(HomeAssistantApp.scStorageKeyTemplates + count, part)) {
                    return;
                }
                count++;
                part = {};
                size = 0;
            }
            part[keys[i]] = data;
            size += length;
        }
        if (size > 0 && store(HomeAssistantApp.scStorageKeyTemplates + count, part)) {
            // The background service only uses the parts when they are complete.
            Storage.setValue(HomeAssistantApp.scStorageKeyTemplates, mTemplatesHash);
        }
    }

    //! Store a value if there is enough memory to do so, see `scStoreMemory`.
    //!
    //! @param key   The storage key.
    //! @param value The value.
    //!
    //! @return True if the value has been stored.
    //
    (:keptStates)
    private static function store(key as Lang.String, value as Lang.Array or Lang.Dictionary) as Lang.Boolean {
        if (System.getSystemStats().freeMemory <= scStoreMemory * storageSize(value)) {
            return false;
        }
        Storage.setValue(key, value);
        return true;
    }

    //! Delete what is stored by `keepTemplates()`, and the states of these templates by the background service.
    //
    (:keptStates)
    private static function forgetTemplates() as Void {
        Storage.deleteValue(HomeAssistantApp.scStorageKeyTemplates);
        for (var i = 0; Storage.getValue(HomeAssistantApp.scStorageKeyTemplates + i) != null; i++) {
            Storage.deleteValue(HomeAssistantApp.scStorageKeyTemplates + i);
            Storage.deleteValue(HomeAssistantApp.scStorageKeyStates + i);
        }
    }

    //! Delete all that is stored by `keepStates()`.
    //
    (:keptStates)
    static function forgetStates() as Void {
        Storage.deleteValue(HomeAssistantApp.scStorageKeyStates);
        forgetTemplates();
    }

    //! Construct the GET request to update all menu items.
    //
    function updateMenuItems() as Void {
        if (mUpdating) {
            // System.println("HomeAssistantMenuUpdater updateMenuItems()");
            var phoneConnected      = System.getDeviceSettings().phoneConnected;
            var connectionAvailable = System.getDeviceSettings().connectionAvailable;
            // In Wi-Fi/LTE execution mode, we should not show an error page but use a toast instead.
            if (Settings.getWifiLteExecutionEnabled() &&
                (! phoneConnected || ! connectionAvailable)) {
                // Notify only once per disconnection cycle
                if (!mNotifiedNoBle) {
                    var toast = WatchUi.loadResource($.Rez.Strings.NoPhone);
                    if (!connectionAvailable) {
                        toast = WatchUi.loadResource($.Rez.Strings.NoInternet);
                    }

                    if (mHasToast) {
                        WatchUi.showToast(toast, null);
                    } else {
                        new Alert({
                            :timeout => Globals.scAlertTimeoutMs,
                            :font    => Graphics.FONT_MEDIUM,
                            :text    => toast,
                            :fgcolor => Graphics.COLOR_WHITE,
                            :bgcolor => Graphics.COLOR_BLACK
                        }).pushView(WatchUi.SLIDE_IMMEDIATE);
                    }
                }
                mNotifiedNoBle = true;
                mUpdating      = false;
                mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
                mUpdateTimer.start(method(:startUpdates), Globals.scWifiPollResumeDelayMs, false);
                return;
            }

            if (! phoneConnected) {
                // System.println("HomeAssistantMenuUpdater updateMenuItems(): No Phone connection, skipping API call.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            } else if (! connectionAvailable) {
                // System.println("HomeAssistantMenuUpdater updateMenuItems(): No Internet connection, skipping API call.");
                ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoInternet) as Lang.String);
                mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            } else {
                mNotifiedNoBle = false;
                compileTemplates();
                // https://developers.home-assistant.io/docs/api/native-app-integration/sending-data/#render-templates
                // System.println("HomeAssistantMenuUpdater updateMenuItems() URL=" + url + ", Template='" + mTemplate + "'");
                // System.println("HomeAssistantMenuUpdater updateMenuItems() mUpdateInFlight=" + mUpdateInFlight);
                if (!mUpdateInFlight) {
                    mUpdateInFlight = true;
                    Communications.makeWebRequest(
                        Settings.getApiUrl() + "/webhook/" + Settings.getWebhookId(),
                        {
                            "type" => "render_template",
                            "data" => mTemplates
                        },
                        {
                            :method       => Communications.HTTP_REQUEST_METHOD_POST,
                            :headers      => Settings.augmentHttpHeaders({
                                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
                            }),
                            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
                        },
                        method(:onReturnUpdateMenuItems)
                    );
                }
            }
        }
    }

    //! Force status updates. Only take action if `Settings.getPollDelay() > 0`. This must be tested
    //! locally as it is then efficient to take alternative action if the test fails.
    //
    function forceStatusUpdates() as Void {
        // An action has just changed something, so do not keep the states from before it.
        if (self has :setStates) {
            setStates(null);
        }
        // Don't mess with updates unless we are using a timer.
        if (Settings.getPollDelay() > 0) {
            mUpdateTimer.stop();
            // For immediate updates:
            // - Record the need for a new update if one is already in flight,
            // - Otherwise just do the update.
            mRefreshWanted = mUpdateInFlight;
            // System.println("HomeAssistantMenuUpdater forceStatusUpdates() mRefreshWanted=" + mRefreshWanted);
            updateMenuItems();
        }
    }
}
