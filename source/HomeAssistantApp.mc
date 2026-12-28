//-----------------------------------------------------------------------------------
//
// Distributed under MIT Licence
//   See https://github.com/house-of-abbey/GarminHomeAssistant/blob/main/LICENSE
//
//-----------------------------------------------------------------------------------
//
// GarminHomeAssistant is a Garmin IQ application written in Monkey C and routinely
// tested on a Venu 2 device. The source code is provided at:
//            https://github.com/house-of-abbey/GarminHomeAssistant
//
// P A Abbey & J D Abbey & Someone0nEarth & moesterheld & vincentezw, 31 October 2023
//
//-----------------------------------------------------------------------------------

using Toybox.Application;
using Toybox.Communications;
using Toybox.Lang;
// Required for callback method definition
typedef Method as Toybox.Lang.Method;
using Toybox.WatchUi;
using Toybox.System;
using Toybox.Application.Properties;
using Toybox.Timer;

//! Application root for GarminHomeAssistant
//
(:glance, :background)
class HomeAssistantApp extends Application.AppBase {
    static const scStorageKeyMenu    as Lang.String = "menu";
    static const scStorageKeyMenuSum as Lang.String = "menu_sum";
    static const scStorageKeyGlance  as Lang.String = "glance";

    private var mApiStatus      as Lang.String?;
    private var mHaMenu         as HomeAssistantView?;  
    private var mMenuUpdater    as HomeAssistantMenuUpdater?;
    private var mGlanceTemplates as Lang.Dictionary? = null;
    private var mGlanceTexts    as Lang.Dictionary? = null;
    private var mQuitTimer      as QuitTimer?;
    private var mGlanceTimer    as Timer.Timer?;
    private var mIsApp          as Lang.Boolean     = false; // Or Widget

    //! Class Constructor
    // 
    function initialize() {
        AppBase.initialize();
        // ATTENTION when adding stuff into this block:
        // Because of the >>GlanceView<<, it should contain only
        // code, which is used as well for the glance:
        // - https://developer.garmin.com/connect-iq/core-topics/glances/
        //
        // Also dealing with resources "Rez" needs attention, too. See
        // "Resource Scopes":
        // - https://developer.garmin.com/connect-iq/core-topics/resources/
        //
        // Classes which are used for the glance view, needed to be tagged
        // with "(:glance)".
    }

    //! Called on application start up
    //!
    //! @param state see `AppBase.onStart()`
    //
    function onStart(state as Lang.Dictionary?) as Void {
        AppBase.onStart(state);
        // ATTENTION when adding stuff into this block:
        // Because of the >>GlanceView<<, it should contain only
        // code, which is used as well for the glance:
        // - https://developer.garmin.com/connect-iq/core-topics/glances/
        //
        // Also dealing with resources "Rez" needs attention, too. See
        // "Resource Scopes":
        // - https://developer.garmin.com/connect-iq/core-topics/resources/
        //
        // Classes which are used for the glance view, needed to be tagged
        // with "(:glance)".
    }

    //! Called when your application is exiting
    //
    //!
    //! @param state see `AppBase.onStop()`
    //
    function onStop(state as Lang.Dictionary?) as Void {
        AppBase.onStop(state);
        // ATTENTION when adding stuff into this block:
        // Because of the >>GlanceView<<, it should contain only
        // code, which is used as well for the glance:
        // - https://developer.garmin.com/connect-iq/core-topics/glances/
        //
        // Also dealing with resources "Rez" needs attention, too. See
        // "Resource Scopes":
        // - https://developer.garmin.com/connect-iq/core-topics/resources/
        //
        // Classes which are used for the glance view, needed to be tagged
        // with "(:glance)".
    }

    //! Returns the initial view of the application.
    //!
    //! @return The initial view.
    //
    function getInitialView() as [ WatchUi.Views ] or [ WatchUi.Views, WatchUi.InputDelegates ] {
        mIsApp       = true;
        mQuitTimer   = new QuitTimer();
        mApiStatus   = WatchUi.loadResource($.Rez.Strings.Checking) as Lang.String;
        Settings.update();

        if (Settings.getApiKey().length() == 0) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): No API key in the application Settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoAPIKey) as Lang.String);
        } else if (Settings.getApiUrl().length() == 0) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): No API URL in the application Settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoApiUrl) as Lang.String);
        } else if (Settings.getApiUrl().substring(-1, Settings.getApiUrl().length()).equals("/")) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): API URL must not have a trailing slash '/'.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.TrailingSlashErr) as Lang.String);
        } else if (Settings.getConfigUrl().length() == 0) {
            // System.println("HomeAssistantApp getInitialView(): No configuration URL in the application settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoConfigUrl) as Lang.String);
        } else if (Settings.getPin() == null) {
            // System.println("HomeAssistantApp getInitialView(): Invalid PIN in application settings.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.SettingsPinError) as Lang.String);
        } else if (! System.getDeviceSettings().phoneConnected and Settings.getWifiLteExecutionEnabled() and ! hasCachedMenu()) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): No Phone connection, no cached menu, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoPhoneNoCache) as Lang.String);
        } else if (! System.getDeviceSettings().phoneConnected and ! Settings.getWifiLteExecutionEnabled()) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): No Phone connection and Wi-Fi disabled, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
        } else if (! System.getDeviceSettings().connectionAvailable and ! Settings.getWifiLteExecutionEnabled()) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
            // System.println("HomeAssistantApp getInitialView(): No Internet connection and Wi-Fi disabled, skipping API call.");
            return ErrorView.create(WatchUi.loadResource($.Rez.Strings.NoInternet) as Lang.String);
        } else {
            var isCached = fetchMenuConfig();
            var ret      = null;
            fetchApiStatus();
            if (isCached) {
                ret = [mHaMenu, new HomeAssistantViewDelegate(true)];
            } else {
                ret = [new WatchUi.View(), new WatchUi.BehaviorDelegate()];
            }
            // Separated from Settings.update() in order to call after fetchMenuConfig() and not call it on changed settings.
            Settings.webhook();
            return ret;
        }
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
        // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: " + responseCode);
        // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Data: " + data);

        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: BLE_HOST_TIMEOUT or BLE_CONNECTION_UNAVAILABLE, Bluetooth connection severed.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                }
                break;

            case Communications.BLE_QUEUE_FULL:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: BLE_QUEUE_FULL, API calls too rapid.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
                }
                break;

            case Communications.NETWORK_REQUEST_TIMED_OUT:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: NETWORK_REQUEST_TIMED_OUT, check Internet connection.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
                }
                break;

            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: INVALID_HTTP_BODY_IN_NETWORK_RESPONSE, check JSON is returned.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                }
                break;

            case Communications.SECURE_CONNECTION_REQUIRED:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: SECURE_CONNECTION_REQUIRED, check API URL setting.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoHTTPS) as Lang.String);
                }
                break;

            case 404:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: 404, page not found. Check Configuration URL setting.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ConfigUrlNotFound) as Lang.String);
                }
                break;

            case 200:
                if (data != null) {
                    if (mIsApp) {
                        var stats = System.getSystemStats(); // stats.* values in bytes
                        System.println("HomeAssistantApp onReturnFetchMenuConfig() Memory: total=" + stats.totalMemory + ", used=" + stats.usedMemory + ", free=" + stats.freeMemory);
                        if (Settings.getCacheConfig()) {
                            // This call can crash a glance with "Error: Out Of Memory Error"
                            // https://forums.garmin.com/developer/connect-iq/i/bug-reports/storage-setvalue-should-handle-memory-limits-gracefully
                            // "Keys and values are limited to 8 KB each, and a total of 128 KB of storage is available."
                            // "Storage.setValue() fails with an uncatchable out-of-memory error."
                            Storage.setValue(scStorageKeyMenu, data as Lang.Dictionary);
                            Storage.setValue(scStorageKeyMenuSum, HomeAssistantMenuUpdater.checksum(data));
                            // Store the smaller glance section of the menu separately so the Glance view can retrieve it within memory limits.
                            var glance = (data as Lang.Dictionary)["glance"];
                            if (glance != null) {
                                Storage.setValue(scStorageKeyGlance, glance as Lang.Dictionary);
                            }
                        }
                    }
                }
                if (mIsApp) {
                    if (data == null) {
                        ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                    } else if (data.size() == 0) {
                        ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoMenu) as Lang.String);
                    } else {
                        buildMenu(data);
                        WatchUi.switchToView(mHaMenu, new HomeAssistantViewDelegate(false), WatchUi.SLIDE_IMMEDIATE);
                    }
                }
                break;

            default:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig(): Unhandled HTTP response code = " + responseCode);
                if (mIsApp) {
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
        return (Storage.getValue(scStorageKeyMenu) as Lang.Dictionary) != null;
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
            var menu = Storage.getValue(scStorageKeyMenu) as Lang.Dictionary;
            if (menu != null and (Settings.getClearCache() || !Settings.getCacheConfig())) {
                // System.println("HomeAssistantApp fetchMenuConfig(): Clearing cached menu on user request.");
                Storage.deleteValue(scStorageKeyMenu);
                Storage.deleteValue(scStorageKeyGlance);
                menu = null;
                Settings.unsetClearCache();
            }
            if (menu == null) {
                // System.println("HomeAssistantApp fetchMenuConfig(): Menu not cached, fetching.");
                fetchMenuConfigBasic(method(:onReturnFetchMenuConfig));
            } else {
                WatchUi.requestUpdate();
                buildMenu(menu);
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
    function fetchMenuConfigBasic(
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
        // System.println("HomeAssistantApp fetchMenuConfigBasic(): Fetching JSON menu.");
        var internetAvailable = System.getDeviceSettings().connectionAvailable;
        if (! System.getDeviceSettings().phoneConnected or ! internetAvailable) {
            // System.println("HomeAssistantApp fetchMenuConfigBasic(): No Phone connection, skipping API call.");
            var errorRez = $.Rez.Strings.NoPhone;
            if (Settings.getWifiLteExecutionEnabled()) {
                errorRez = $.Rez.Strings.NoPhoneNoCache;
            } else if (! internetAvailable) {
                errorRez = $.Rez.Strings.Unavailable;
            }
            if (!mIsApp) {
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

    //! Build the menu and store in `mHaMenu`. Then start updates if necessary.
    //!
    //! @param menu The dictionary derived from the JSON menu fetched by `fetchMenuConfig()`.
    //
    private function buildMenu(menu as Lang.Dictionary) {
        mHaMenu      = new HomeAssistantView(menu, null);
        mMenuUpdater = new HomeAssistantMenuUpdater(self, mHaMenu);
        mQuitTimer.begin();
        if (!Settings.getWebhookId().equals("") && !Settings.getClearWebhookId()) {
            startUpdates();
        } // If not, this will be done via a chain in Settings.webhook() and mWebhookManager.requestWebhookId() that registers the sensors.
    }

    //! See `HomeAssistantMenuUpdater.startUpdates()`.
    //
    function startUpdates() as Void {
        if (mMenuUpdater != null) {
            mMenuUpdater.startUpdates();
        }
    }

    //! See `HomeAssistantMenuUpdater.updateMenuItems()`.
    //
    function updateMenuItems() as Void {
        if (mMenuUpdater != null) {
            mMenuUpdater.updateMenuItems();
        }
    }

    //! See `HomeAssistantMenuUpdater.forceStatusUpdates()`.
    //
    function forceStatusUpdates() as Void {
        if (mMenuUpdater != null) {
            mMenuUpdater.forceStatusUpdates();
        }
    }

    //! Extract the optional templates to override the default glance view.
    //
   function glanceTemplate() {
        var glance = Storage.getValue(scStorageKeyGlance) as Lang.Dictionary;
        if ((glance != null) && (glance["type"] != null)) {
            if (glance["type"].equals("info")) {
                mGlanceTemplates = {};
                for (var i = 0; i < HomeAssistantGlanceView.scFields.size(); i++) {
                    var field = HomeAssistantGlanceView.scFields[i];
                    if (glance[field] != null) {
                        mGlanceTemplates[field] = { "template" => glance[field] };
                    }
                }
                // System.println("HomeAssistantApp glanceTemplate() " + mGlanceTemplates);
            } else { // if glance["type"].equals("status")
                mGlanceTemplates = null;
            }
        }
   }

    //! Callback function after completing the GET request to fetch the API status.
    //!
    //! @param responseCode Response code.
    //! @param data         Response data.
    //
    function onReturnFetchApiStatus(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary or Lang.String
    ) as Void {
        // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: " + responseCode);
        // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Data: " + data);

        var status = WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String;
        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: BLE_HOST_TIMEOUT or BLE_CONNECTION_UNAVAILABLE, Bluetooth connection severed.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                }
                break;

            case Communications.BLE_QUEUE_FULL:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: BLE_QUEUE_FULL, API calls too rapid.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
                }
                break;

            case Communications.NETWORK_REQUEST_TIMED_OUT:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: NETWORK_REQUEST_TIMED_OUT, check Internet connection.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
                }
                break;

            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: INVALID_HTTP_BODY_IN_NETWORK_RESPONSE, check JSON is returned.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoJson) as Lang.String);
                }
                break;

            case Communications.SECURE_CONNECTION_REQUIRED:
                // System.println("HomeAssistantApp onReturnFetchMenuConfig() Response Code: SECURE_CONNECTION_REQUIRED, check API URL setting.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoHTTPS) as Lang.String);
                }
                break;

            case 404:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: 404, page not found. Check Configuration URL setting.");
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.ConfigUrlNotFound) as Lang.String);
                }
                break;

            case 200:
                // System.println("HomeAssistantApp onReturnFetchApiStatus() Response Code: 200.");
                if ((data instanceof Lang.Dictionary) && "API running.".equals(data.get("message"))) {
                    status = WatchUi.loadResource($.Rez.Strings.Available) as Lang.String;
                } else {
                    if (mIsApp) {
                        ErrorView.show("API " + status + ".");
                    }
                }
                break;

            default:
                // System.println("HomeAssistantApp onReturnFetchApiStatus(): Unhandled HTTP response code = " + responseCode);
                if (mIsApp) {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.UnhandledHttpErr) as Lang.String + responseCode);
                }
        }
        setApiStatus(status);
        WatchUi.requestUpdate();
    }

    //! Construct the GET request to test the API status, is it accessible?
    //
    function fetchApiStatus() as Void {
        var phoneConnected = System.getDeviceSettings().phoneConnected;
        var connectionAvailable = System.getDeviceSettings().connectionAvailable;

        // System.println("HomeAssistantApp fetchApiStatus(): API URL = " + Settings.getApiUrl());
        if (Settings.getApiUrl().equals("")) {
            setApiStatus(WatchUi.loadResource($.Rez.Strings.Unconfigured) as Lang.String);
            WatchUi.requestUpdate();
        } else {
            if (mIsApp && Settings.getWifiLteExecutionEnabled() && (! phoneConnected || ! connectionAvailable)) {
                // System.println("HomeAssistantApp fetchApiStatus(): In-app Wifi mode (No Phone and Internet connection), early return.");
                return;
            } else if (! phoneConnected) {
                // System.println("HomeAssistantApp fetchApiStatus(): No Phone connection, skipping API call.");
                setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
                if (!mIsApp) {
                    WatchUi.requestUpdate();
                } else {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
                }
            } else if (! connectionAvailable) {
                // System.println("HomeAssistantApp fetchApiStatus(): No Internet connection, skipping API call.");
                setApiStatus(WatchUi.loadResource($.Rez.Strings.Unavailable) as Lang.String);
                if (!mIsApp) {
                    WatchUi.requestUpdate();
                } else {
                    ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoInternet) as Lang.String);
                }
            } else {
                Communications.makeWebRequest(
                    Settings.getApiUrl() + "/",
                    null,
                    {
                        :method       => Communications.HTTP_REQUEST_METHOD_GET,
                        :headers      => Settings.augmentHttpHeaders({
                            "Authorization" => "Bearer " + Settings.getApiKey()
                        }),
                        :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
                    },
                    method(:onReturnFetchApiStatus)
                );
            }
        }
    }


    //! Callback function after completing the GET request to render the glance template.
    //!
    //! @param responseCode Response code.
    //! @param data         Response data.
    //
    function onReturnFetchGlanceContent(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary or Lang.String
    ) as Void {
        // System.println("HomeAssistantApp onReturnFetchGlanceContent() Response Code: " + responseCode);
        // System.println("HomeAssistantApp onReturnFetchGlanceContent() Response Data: " + data);

        switch (responseCode) {
            case Communications.BLE_HOST_TIMEOUT:
            case Communications.BLE_CONNECTION_UNAVAILABLE:
            case Communications.BLE_QUEUE_FULL:
            case Communications.NETWORK_REQUEST_TIMED_OUT:
            case Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE:
            case 404:
                break;

            case 200:
                if ((data != null) && (data instanceof Lang.Dictionary)) {
                    mGlanceTexts = data;
                }
                WatchUi.requestUpdate();
                break;
        }
        WatchUi.requestUpdate();
    }

    //! Construct the GET request to convert the optional glance templates to text for display.
    //
    function fetchGlanceContent() as Void {
        if (mGlanceTemplates != null && mGlanceTemplates.size() > 0) {
            // https://developers.home-assistant.io/docs/api/native-app-integration/sending-data/#render-templates
            Communications.makeWebRequest(
                Settings.getApiUrl() + "/webhook/" + Settings.getWebhookId(),
                {
                    "type" => "render_template",
                    "data" => mGlanceTemplates
                },
                {
                    :method       => Communications.HTTP_REQUEST_METHOD_POST,
                    :headers      => Settings.augmentHttpHeaders({
                        "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
                    }),
                    :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
                },
                method(:onReturnFetchGlanceContent)
            );
        }
    }

    //! Record the API status result.
    //!
    //! @param s A string describing the API status
    //
    function setApiStatus(s as Lang.String) {
        mApiStatus = s;
        publishApiStatus(formatApiStatus(s));
    }

    function publishApiStatus(s as Lang.String) as Void {
        // The resource guard excludes devices without a declared publisher.
        if ((Toybox has :Complications) && ($.Rez.Strings has :ComplicationUnchecked)) {
            Toybox.Complications.updateComplication(0, {
                :value => s
            });
        }
    }

    function formatApiStatus(s as Lang.String) as Lang.String {
        if (s.equals(WatchUi.loadResource($.Rez.Strings.Available))) {
            return "OK";
        }
        if (s.equals(WatchUi.loadResource($.Rez.Strings.Unavailable)) ||
            s.equals(WatchUi.loadResource($.Rez.Strings.Unconfigured))) {
            return "ERR";
        }
        return "?";
    }

    //! Return the API status result.
    //!
    //! @return A string describing the API status
    //
    function getApiStatus() as Lang.String {
        return mApiStatus;
    }

    //! Return the optional glance text that overrides the default glance content. This
    //! is derived from the glance template.
    //!
    //! @return A string derived from the glance template (or null)
    //
    function getGlanceText() as Lang.String? {
        return (mGlanceTexts == null) ? null : mGlanceTexts["content"];
    }

    //! Return all the rendered fields of the customised glance, see `HomeAssistantGlanceView.scFields`.
    //!
    //! @return A dictionary with the field names as keys (or null)
    //
    function getGlanceTexts() as Lang.Dictionary? {
        return mGlanceTexts;
    }

    //! Return the Menu construction status.
    //!
    //! @return A Boolean indicating if the menu is loaded into the application.
    //
    function isHomeAssistantMenuLoaded() as Lang.Boolean {
        return mHaMenu != null;
    }

    //! Make the menu visible on the watch face.
    //
    function pushHomeAssistantMenuView() as Void {
        WatchUi.pushView(mHaMenu, new HomeAssistantViewDelegate(true), WatchUi.SLIDE_IMMEDIATE);
    }

    //! Return the timer used to quit the application.
    //!
    //! @return Timer object
    //
    function getQuitTimer() as QuitTimer {
        return mQuitTimer;
    }

    //! Return the glance view.
    //!
    //! @return The glance view
    //
    function getGlanceView() as [ WatchUi.GlanceView ] or [ WatchUi.GlanceView, WatchUi.GlanceViewDelegate ] or Null {
        mIsApp      = false; // A bit unnecessary given the default
        mApiStatus  = WatchUi.loadResource($.Rez.Strings.Checking) as Lang.String;
        Settings.update();
        glanceTemplate();
        updateStatus();
        mGlanceTimer = new Timer.Timer();
        mGlanceTimer.start(method(:updateStatus), Globals.scApiBackoffMs, true);
        // Although this is now known immediately, wait before displaying so the status can be seen first.
        return [new HomeAssistantGlanceView(self)];
    }

    //! Return the glance theme.
    //!
    //! @return The glance colour
    //
    function getGlanceTheme() as Application.AppBase.GlanceTheme {
        return Application.AppBase.GLANCE_THEME_LIGHT_BLUE;
    }

    //! Update the menu and API statuses. Required for the Glance update timer.
    //
    function updateStatus() as Void {
        fetchApiStatus();
        if (!Settings.getWebhookId().equals("") && !Settings.getClearWebhookId()) {
            fetchGlanceContent();
        }
    }

    //! Code for when the application settings are updated.
    //
    function onSettingsChanged() as Void {
        // System.println("HomeAssistantApp onSettingsChanged()");
        Settings.update();
        publishApiStatus("?");
    }

    //! Called each time the Registered Temporal Event is to be invoked. So the object is created each time
    //! on request and then destroyed on completion (to save resources).
    //
    function getServiceDelegate() as [ System.ServiceDelegate ] {
        return [new BackgroundServiceDelegate()];
    }

    //! Determine is we are a glance or the full application. Glances should be considered to be separate applications.
    //!
    //! @return We are an application (if not we're a glance)
    //
    function getIsApp() as Lang.Boolean {
        return mIsApp;
    }

    //! Returns a SyncDelegate for this App
    //!
    //! @return a SyncDelegate or null
    //
    public function getSyncDelegate() as Communications.SyncDelegate? {
        return new HomeAssistantSyncDelegate();
    }
}

//! Global function to return the application object.
//!
//! @return The application object.
//
(:glance, :background)
function getApp() as HomeAssistantApp {
    return Application.getApp() as HomeAssistantApp;
}
