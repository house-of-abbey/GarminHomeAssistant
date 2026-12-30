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
using Toybox.Lang;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

//! Loads the menu when the application is opened, from the cache or else from its URL.
//!
//! NB. This is not a part of `HomeAssistantApp` because that class is always loaded for a glance and for the
//! background service too, where there is no menu and little memory. So do not annotate this class with
//! "(:glance)" or "(:background)".
//
class HomeAssistantMenuLoader {
    //! The time in ms for the cached menu to be displayed before `connect()`.
    private static const scConnectDelayMs as Lang.Number = 100;

    private var mApp          as HomeAssistantApp;
    private var mMenu         as HomeAssistantView?;
    private var mConnectTimer as Timer.Timer?;

    //! Class Constructor
    //!
    //! @param app The application object.
    //
    function initialize(app as HomeAssistantApp) {
        mApp = app;
    }

    //! Returns the initial view of the application, see `HomeAssistantApp.getInitialView()`.
    //!
    //! @return The menu if it is cached, a blank view while it is fetched, or an error.
    //
    function getInitialView() as [ WatchUi.Views ] or [ WatchUi.Views, WatchUi.InputDelegates ] {
        if (Settings.getApiKey().length() == 0) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): No API key in the application Settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoAPIKey) as Lang.String);
        } else if (Settings.getApiUrl().length() == 0) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): No API URL in the application Settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoApiUrl) as Lang.String);
        } else if (Settings.getApiUrl().substring(-1, Settings.getApiUrl().length()).equals("/")) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): API URL must not have a trailing slash '/'.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.TrailingSlashErr) as Lang.String);
        } else if (Settings.getConfigUrl().length() == 0) {
            // System.println("HomeAssistantMenuLoader getInitialView(): No configuration URL in the application settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoConfigUrl) as Lang.String);
        } else if (Settings.getPin() == null) {
            // System.println("HomeAssistantMenuLoader getInitialView(): Invalid PIN in application settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.SettingsPinError) as Lang.String);
        } else if (! System.getDeviceSettings().phoneConnected and Settings.getWifiLteExecutionEnabled() and ! hasCachedMenu()) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): No Phone connection, no cached menu, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoPhoneNoCache) as Lang.String);
        } else if (! System.getDeviceSettings().phoneConnected and ! Settings.getWifiLteExecutionEnabled()) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): No Phone connection and Wi-Fi disabled, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
        } else if (! System.getDeviceSettings().connectionAvailable and ! Settings.getWifiLteExecutionEnabled()) {
            mApp.setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantMenuLoader getInitialView(): No Internet connection and Wi-Fi disabled, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoInternet) as Lang.String);
        } else {
            var isCached = fetchMenuConfig();
            var ret      = null;
            if (isCached) {
                // Display the menu first, as connecting would delay it.
                mConnectTimer = new Timer.Timer();
                mConnectTimer.start(method(:connect), scConnectDelayMs, false);
                ret = [mMenu, new HomeAssistantViewDelegate(true)];
            } else {
                connect();
                ret = [new WatchUi.View(), new WatchUi.BehaviorDelegate()];
            }
            return ret;
        }
    }

    //! Start everything that is not required to display the menu.
    //
    function connect() as Void {
        mConnectTimer = null;
        startUpdates();
        mApp.fetchApiStatus();
        // Separated from Settings.update() in order to call after fetchMenuConfig() and not call it on changed settings.
        Settings.webhook();
    }

    //! Start to update the menu, if there is one yet.
    //
    private function startUpdates() as Void {
        if (!Settings.getWebhookId().equals("") && !Settings.getClearWebhookId()) {
            mApp.startUpdates();
        } // If not, this will be done via a chain in Settings.webhook() and mWebhookManager.requestWebhookId() that registers the sensors.
    }

    //! Callback function after completing the GET request to fetch the configuration menu.
    //!
    //! @param responseCode Response code.
    //! @param data         Response data.
    //
    function onReturnFetchMenuConfig(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary or Lang.String
    ) as Void {
        // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: " + responseCode);
        // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Data: " + data);

        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: BLE_HOST_TIMEOUT or BLE_CONNECTION_UNAVAILABLE, Bluetooth connection severed.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                }
                break;

            case Communications.BLE_QUEUE_FULL:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: BLE_QUEUE_FULL, API calls too rapid.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
                }
                break;

            case Communications.NETWORK_REQUEST_TIMED_OUT:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: NETWORK_REQUEST_TIMED_OUT, check Internet connection.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
                }
                break;

            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: INVALID_HTTP_BODY_IN_NETWORK_RESPONSE, check JSON is returned.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                }
                break;

            case Communications.SECURE_CONNECTION_REQUIRED:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: SECURE_CONNECTION_REQUIRED, check API URL setting.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoHTTPS) as Lang.String);
                }
                break;

            case 404:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig() Response Code: 404, page not found. Check Configuration URL setting.");
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ConfigUrlNotFound) as Lang.String);
                }
                break;

            case 200:
                if (data != null) {
                    if (mApp.getIsApp()) {
                        var stats = System.getSystemStats(); // stats.* values in bytes
                        // NB. The workflow "Connect IQ Memory CI" searches the log for this text.
                        System.println("HomeAssistantApp onReturnFetchMenuConfig() Memory: total=" + stats.totalMemory + ", used=" + stats.usedMemory + ", free=" + stats.freeMemory);
                        if (Settings.getCacheConfig()) {
                            // This call can crash a glance with "Error: Out Of Memory Error"
                            // https://forums.garmin.com/developer/connect-iq/i/bug-reports/storage-setvalue-should-handle-memory-limits-gracefully
                            // "Keys and values are limited to 8 KB each, and a total of 128 KB of storage is available."
                            // "Storage.setValue() fails with an uncatchable out-of-memory error."
                            Storage.setValue(HomeAssistantApp.scStorageKeyMenu, data as Lang.Dictionary);
                            Storage.setValue(HomeAssistantApp.scStorageKeyMenuSum, HomeAssistantMenuUpdater.checksum(data));
                            // Store the smaller glance section of the menu separately so the Glance view can retrieve it within memory limits.
                            var glance = (data as Lang.Dictionary)["glance"];
                            if (glance != null) {
                                Storage.setValue(HomeAssistantApp.scStorageKeyGlance, glance as Lang.Dictionary);
                            }
                        }
                    }
                }
                if (mApp.getIsApp()) {
                    if (data == null) {
                        ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                    } else if (data.size() == 0) {
                        ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoMenu) as Lang.String);
                    } else {
                        mMenu = mApp.buildMenu(data);
                        WatchUi.switchToView(mMenu, new HomeAssistantViewDelegate(false), WatchUi.SLIDE_IMMEDIATE);
                        startUpdates();
                    }
                }
                break;

            default:
                // System.println("HomeAssistantMenuLoader onReturnFetchMenuConfig(): Unhandled HTTP response code = " + responseCode);
                if (mApp.getIsApp()) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.UnhandledHttpErr) as Lang.String + responseCode);
                }
                break;
        }
        WatchUi.requestUpdate();
    }

    //! Can we use the cached menu?
    //!
    //! @return Return true if there's a menu in cache, and if the user has enabled the cache and 
    //!         has not requested to have the cache refreshed.
    //
    function hasCachedMenu() as Lang.Boolean {
        if (Settings.getClearCache() || !Settings.getCacheConfig()) {
            return false;
        }
        return (Storage.getValue(HomeAssistantApp.scStorageKeyMenu) as Lang.Dictionary) != null;
    }

    //! Fetch the menu configuration over HTTPS, which might be locally cached.
    //!
    //! @return Return true if the menu came from the cache, otherwise false. This is because fetching
    //!         the menu when not in the cache is asynchronous and affects how the views are managed.
    //
    function fetchMenuConfig() as Lang.Boolean {
        // System.println("Menu URL = " + Settings.getConfigUrl());
        if (Settings.getConfigUrl().equals("")) {
            WatchUi.requestUpdate();
        } else {
            var menu = Storage.getValue(HomeAssistantApp.scStorageKeyMenu) as Lang.Dictionary;
            if (menu != null and (Settings.getClearCache() || !Settings.getCacheConfig())) {
                // System.println("HomeAssistantMenuLoader fetchMenuConfig(): Clearing cached menu on user request.");
                Storage.deleteValue(HomeAssistantApp.scStorageKeyMenu);
                Storage.deleteValue(HomeAssistantApp.scStorageKeyGlance);
                Storage.deleteValue(HomeAssistantApp.scStorageKeyTexts);
                if (HomeAssistantMenuUpdater has :forgetStates) {
                    HomeAssistantMenuUpdater.forgetStates();
                }
                menu = null;
                Settings.unsetClearCache();
            }
            if (menu == null) {
                // System.println("HomeAssistantMenuLoader fetchMenuConfig(): Menu not cached, fetching.");
                fetchMenuConfigBasic(method(:onReturnFetchMenuConfig));
            } else {
                WatchUi.requestUpdate();
                mMenu = mApp.buildMenu(menu);
                return true;
            }
        }
        return false;
    }

    //! The basic API call to fetch the menu configuration, with cache management issues managed by external supporting
    //! code. This is factored out separately so that it can be reused to check and validate the cached menu.
    //!
    //! @param responseCallback The method to call on completion of the GET request.
    //
    static function fetchMenuConfigBasic(
        responseCallback as (
            Method(
                responseCode as Lang.Number,
                data         as Lang.Dictionary or Lang.String or Null
            ) as Void
        ) or (
            Method(
                responseCode as Lang.Number,
                data         as Lang.Dictionary or Lang.String or Null,
                context      as Lang.Object
            ) as Void
        )
    ) {
        // System.println("HomeAssistantMenuLoader fetchMenuConfigBasic(): Fetching JSON menu.");
        var internetAvailable = System.getDeviceSettings().connectionAvailable;
        if (! System.getDeviceSettings().phoneConnected or ! internetAvailable) {
            // System.println("HomeAssistantMenuLoader fetchMenuConfigBasic(): No Phone connection, skipping API call.");
            var errorRez = $.Rez.Strings.NoPhone;
            if (Settings.getWifiLteExecutionEnabled()) {
                errorRez = $.Rez.Strings.NoPhoneNoCache;
            } else if (! internetAvailable) {
                errorRez = $.Rez.Strings.Unavailable;
            }
            if (!getApp().getIsApp()) {
                WatchUi.requestUpdate();
            } else {
                ErrorView.show(WatchUi.loadResource(errorRez) as Lang.String);
            }
        } else {
            Communications.makeWebRequest(
                Settings.getConfigUrl(),
                null,
                {
                    :method       => Communications.HTTP_REQUEST_METHOD_GET,
                    :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
                    :headers      => Settings.augmentHttpHeaders({})
                },
                responseCallback
            );
        }
    }
}
