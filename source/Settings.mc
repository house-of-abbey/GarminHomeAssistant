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
using Toybox.Application.Properties;
using Toybox.Application.Storage;
using Toybox.WatchUi;
using Toybox.System;
// Battery Level Reporting
using Toybox.Background;

//! Home Assistant settings. 
//!
//! This class is the layer between the Properties and the application, which must only read the settings through it.
//! The exception is the background service. It lives for a few seconds and has little memory, so it reads the few
//! properties it needs directly.
//!
//! `update()` keeps a copy of the values. The refresh intervals have no copy, their getters read the property. They are
//! rarely used, and a copy would take memory in the glance and the background service, which load this class too.
//!
//! <em>WARNING!</em> Careful putting ErrorView.show() calls in here. They need to be
//! guarded so that they do not get called when only displaying the glance view.
//
(:glance, :background)
class Settings {
    static const scStorageKeySensorsEn as Lang.String = "sensors_enabled";

    private static var mApiKey                as Lang.String? = "";
    private static var mWebhookId             as Lang.String? = "";
    private static var mApiUrl                as Lang.String? = "";
    private static var mConfigUrl             as Lang.String? = "";
    private static var mCacheConfig           as Lang.Boolean = false;
    private static var mClearCache            as Lang.Boolean = false;
    private static var mMenuCheck             as Lang.Boolean = false;
    private static var mVibrate               as Lang.Boolean = false;
    private static var mWifiLteExecution      as Lang.Boolean = false;
    //! seconds
    private static var mAppTimeout            as Lang.Number  = 0;
    //! seconds
    private static var mPollDelay             as Lang.Number  = 0;
    //! seconds
    private static var mConfirmTimeout        as Lang.Number  = 3;
    private static var mPin                   as Lang.String? = "0000";
    private static var mMenuAlignment         as Lang.Number  = WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT;
    private static var mShowTypeIcons         as Lang.Boolean = true;
    private static var mIsSensorsEnabled      as Lang.Boolean = false;
    //! Additional user configurable HTTP header 1 key
    private static var mUserHeader1Name       as Lang.String? = null;
    //! Additional user configurable HTTP header 1 value
    private static var mUserHeader1Value      as Lang.String? = null;
    //! Additional user configurable HTTP header 2 key
    private static var mUserHeader2Name       as Lang.String? = null;
    //! Additional user configurable HTTP header 2 value
    private static var mUserHeader2Value      as Lang.String? = null;
    private static var mClearWebhookId        as Lang.Boolean = false;
    private static var mIsApp                 as Lang.Boolean = false;
    private static var mHasService            as Lang.Boolean = false;
    //! Must keep the object so it doesn't get garbage collected.
    private static var mWebhookManager        as WebhookManager?;

    //! Called on application start and then whenever the settings are changed.
    //
    static function update() {
        mIsApp                 = getApp().getIsApp();
        mApiKey                = Properties.getValue("api_key");
        mWebhookId             = Properties.getValue("webhook_id");
        mApiUrl                = Properties.getValue("api_url");
        mConfigUrl             = Properties.getValue("config_url");
        mCacheConfig           = Properties.getValue("cache_config");
        mClearCache            = Properties.getValue("clear_cache");
        mMenuCheck             = Properties.getValue("enable_menu_update_check");
        mWifiLteExecution      = Properties.getValue("wifi_lte_execution");
        mVibrate               = Properties.getValue("enable_vibration");
        mAppTimeout            = Properties.getValue("app_timeout");
        mPollDelay             = Properties.getValue("poll_delay_combined");
        mConfirmTimeout        = Properties.getValue("confirm_timeout");
        mPin                   = validatePin();
        mMenuAlignment         = Properties.getValue("menu_alignment");
        mShowTypeIcons         = Properties.getValue("show_type_icons");
        mIsSensorsEnabled      = Properties.getValue("enable_battery_level");
        mClearWebhookId        = Properties.getValue("clear_webhook_id");
        updateHttpHeaders();

        if (mIsApp && mMenuCheck && !mCacheConfig) {
            unsetMenuCheck();
            // Tell the user
            if (WatchUi has :showToast) {
                WatchUi.showToast(WatchUi.loadResource($.Rez.Strings.MenuCheckDisabled) as Lang.String, null);
            //} else {
                // NB. Cannot show an Alert() here.
            }
        }
    }

    //! Read only the user's HTTP headers, for the background service which does not need the other settings.
    //
    static function updateHttpHeaders() as Void {
        mUserHeader1Name       = Properties.getValue("user_http_header1_name");
        mUserHeader1Value      = Properties.getValue("user_http_header1_value");
        mUserHeader2Name       = Properties.getValue("user_http_header2_name");
        mUserHeader2Value      = Properties.getValue("user_http_header2_value");
    }

    //! A webhook is required for non-privileged API calls.
    //
    static function webhook() {
        if (System has :ServiceDelegate) {
            mHasService = true;
        }

        // Manage this inside the application or widget only (not a glance or background service process)
        if (mIsApp) {
            if (mHasService) {
                if (System.getDeviceSettings().phoneConnected) {
                    if (getClearWebhookId()) {
                        clearWebhookId();
                    }
                    mWebhookManager = new WebhookManager();
                    if (getWebhookId().equals("")) {
                        // System.println("Settings update(): Doing full webhook & sensor creation.");
                        mWebhookManager.requestWebhookId();
                    } else {
                        // System.println("Settings update(): Doing just sensor creation.");
                        // We already have a Webhook ID, so just enable or disable the sensor in Home Assistant.
                        // Storage.getValue(scStorageKeySensorsEn) returns true, false, or null
                        if (mIsSensorsEnabled != Storage.getValue(scStorageKeySensorsEn)) {
                            Storage.setValue(scStorageKeySensorsEn, mIsSensorsEnabled);
                            mWebhookManager.registerWebhookSensors();
                        }
                    }
                    mWebhookManager.registerBackgroundEvents();
                }
            } else {
                // Explicitly disable the background event which persists when the application closes.
                // If !mHasService disable the Settings option as user feedback
                unsetIsSensorsEnabled();
                unsetWebhookId();
            }
        }
        // System.println("Settings webhook(): getTemporalEventRegisteredTime() = " + Background.getTemporalEventRegisteredTime());
        // if (Background.getTemporalEventRegisteredTime() != null) {
        //     System.println("Settings webhook(): getTemporalEventRegisteredTime().value() = " + Background.getTemporalEventRegisteredTime().value().format("%d") + " seconds");
        // } else {
        //     System.println("Settings webhook(): getTemporalEventRegisteredTime() = null");
        // }
     }

    //! Get the API key supplied as part of the Settings.
    //!
    //! @return The API Key
    //
    static function getApiKey() as Lang.String {
        if (mApiKey == null) {
            return "";
        } else {
            return mApiKey;
        }
    }

    //! Get the Webhook ID supplied as part of the Settings.
    //!
    //! @return The Webhook ID
    //
    static function getWebhookId() as Lang.String {
        if (mWebhookId == null) {
            return "";
        } else {
            return mWebhookId;
        }
    }

    //! Set the Webhook ID supplied as part of the Settings.
    //!
    //! @param webhookId The Webhook ID value to be saved.
    //
    static function setWebhookId(webhookId as Lang.String) {
        mWebhookId = webhookId;
        Properties.setValue("webhook_id", mWebhookId);
    }

    //! Delete the Webhook ID saved as part of the Settings.
    //
    static function unsetWebhookId() {
        mWebhookId = "";
        Properties.setValue("webhook_id", mWebhookId);
    }

    //! Get the API URL supplied as part of the Settings.
    //!
    //! @return The API URL
    //
    static function getApiUrl() as Lang.String {
        if (mApiUrl == null) {
            return "";
        } else {
            return mApiUrl;
        }
    }

    //! Get the menu configuration URL supplied as part of the Settings.
    //!
    //! @return The menu configuration URL
    //
    static function getConfigUrl() as Lang.String {
        if (mConfigUrl == null) {
            return "";
        } else {
            return mConfigUrl;
        }
    }

    //! Get the menu cache Boolean option supplied as part of the Settings.
    //!
    //! @return Boolean for whether the menu should be cached to save application
    //!         start up time.
    //
    static function getCacheConfig() as Lang.Boolean {
        return mCacheConfig;
    }

    //! Get the clear cache Boolean option supplied as part of the Settings.
    //!
    //! @return Boolean for whether the cache should be cleared next time the
    //!         application is started, forcing a menu refresh.
    //
    static function getClearCache() as Lang.Boolean {
        return mClearCache;
    }

    //! Unset the clear cache Boolean option supplied as part of the Settings.
    //
    static function unsetClearCache() {
        mClearCache = false;
        Properties.setValue("clear_cache", mClearCache);
    }

    //! Get the menu check Boolean option supplied as part of the Settings.
    //!
    //! @return Boolean for whether the menu should be checked for updates when
    //!         the application is started, and the cache updated ready for the
    //!         next time the application is restarted.
    //
    static function getMenuCheck() as Lang.Boolean {
        return mMenuCheck;
    }

    //! Unset the menu check Boolean option supplied as part of the Settings. This
    //! option should only be set when the menu definition is cached too.
    //
    static function unsetMenuCheck() {
        mMenuCheck = false;
        Properties.setValue("enable_menu_update_check", mMenuCheck);
    }

    //! Get the value of the Wi-Fi/LTE toggle in settings.
    //!
    //! @return The state of the toggle.
    //
    static function getWifiLteExecutionEnabled() as Lang.Boolean {
        // Wi-Fi/LTE sync execution on a cached menu
        if (!mCacheConfig) {
            return false;
        }
        return mWifiLteExecution;
    }

    //! Get the vibration Boolean option supplied as part of the Settings.
    //!
    //! @return Boolean for whether vibration is enabled.
    //
    static function getVibrate() as Lang.Boolean {
        return mVibrate;
    }

    //! Get the application timeout value supplied as part of the Settings.
    //!
    //! @return The application timeout in milliseconds.
    //
    static function getAppTimeout() as Lang.Number {
        return mAppTimeout * 1000; // Convert to milliseconds
    }

    //! Get the application API polling interval supplied as part of the Settings.
    //!
    //! @return The application API polling interval in milliseconds.
    //
    static function getPollDelay() as Lang.Number {
        return mPollDelay * 1000; // Convert to milliseconds
    }

    //! Get the menu item confirmation delay supplied as part of the Settings.
    //!
    //! @return The menu item confirmation delay in milliseconds.
    //
    static function getConfirmTimeout() as Lang.Number {
        return mConfirmTimeout * 1000; // Convert to milliseconds
    }

    //! Get the menu item security PIN supplied as part of the Settings.
    //!
    //! @return The menu item security PIN.
    //
    static function getPin() as Lang.String? {
        return mPin;
    }

    //! Check the user selected PIN confirms to 4 digits as a string.
    //!
    //! @return The validated 4 digit string.
    //
    private static function validatePin() as Lang.String? {
        var pin = Properties.getValue("pin");
        if (pin.toNumber() == null || pin.length() != 4) {
            return null;
        }
        return pin;
    }

    //! Get the menu item alignment as part of the Settings.
    //!
    //! @return The menu item alignment.
    //
    static function getMenuAlignment() as Lang.Number {
        return mMenuAlignment; // Either WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_RIGHT or WatchUi.MenuItem.MENU_ITEM_LABEL_ALIGN_LEFT
    }

    //! Is the display of menu type icons enabled?
    //!
    //! @return Boolean for whether a menu item should show the type icon.
    //
    static function isShowTypeIcons() as Lang.Boolean {
        return mShowTypeIcons;
    }

    //! Is logging of the watch sensors enabled? E.g. battery, activity etc.
    //!
    //! @return Boolean for whether logging of the watch sensors is enabled.
    //
    static function IsSensorsEnabled() as Lang.Boolean {
        return mIsSensorsEnabled;
    }

    //! Disable logging of the watch's sensors.
    //
    static function unsetIsSensorsEnabled() {
        mIsSensorsEnabled = false;
        Properties.setValue("enable_battery_level", mIsSensorsEnabled);
        if (mHasService and (Background.getTemporalEventRegisteredTime() != null)) {
            Background.deleteTemporalEvent();
            Background.deleteActivityCompletedEvent();
        }
    }

    //! Get the watch sensors reporting interval supplied as part of the Settings.
    //!
    //! @return The interval in minutes.
    //
    static function getBatteryRefreshRate() as Lang.Number {
        return Properties.getValue("battery_level_refresh_rate") as Lang.Number;
    }

    //! Get the glance refresh interval supplied as part of the Settings.
    //!
    //! @return The interval in minutes, or 0 for no refresh.
    //
    static function getGlanceRefreshRate() as Lang.Number {
        return getRefreshRate("glance_refresh_rate");
    }

    //! Get the menu refresh interval supplied as part of the Settings.
    //!
    //! @return The interval in minutes, or 0 for no refresh.
    //
    static function getMenuRefreshRate() as Lang.Number {
        return getRefreshRate("menu_refresh_rate");
    }

    //! Get a refresh interval, which is at least the minimum for a timed activity. A shorter one is replaced in the
    //! properties too, so that the user can see the value in use. The settings cannot enforce the minimum, as 0 turns the
    //! refresh off.
    //!
    //! @param key The property with the interval.
    //!
    //! @return The interval in minutes, or 0 for no refresh.
    //
    private static function getRefreshRate(key as Lang.String) as Lang.Number {
        var rate = Properties.getValue(key) as Lang.Number;
        if (rate > 0 && rate < 5) {
            rate = 5;
            Properties.setValue(key, rate);
        }
        return rate;
    }

    //! Augment the HTTP header options passed in with the user configurable HTTP header key and value.
    //!
    //! @param options The HTTP header options to augment.
    //!
    //! @return The augmented HTTP header options.
    //
    static function augmentHttpHeaders(options as Lang.Dictionary) {
        // Use 'm.length() > 0' here in preference to 'm != ""' or '.equals("")'. They make the App crash on device but not in simulation.
        if (mUserHeader1Name != null && mUserHeader1Name.length() > 0 && mUserHeader1Value != null && mUserHeader1Value.length() > 0) {
            options[mUserHeader1Name] = mUserHeader1Value;
        }
        if (mUserHeader2Name != null && mUserHeader2Name.length() > 0 && mUserHeader2Value != null && mUserHeader2Value.length() > 0) {
            options[mUserHeader2Name] = mUserHeader2Value;
        }
        return options;
    }

    //! Get the clear cache Boolean option supplied as part of the Settings.
    //!
    //! @return Boolean for whether the cache should be cleared next time the
    //!         application is started, forcing a menu refresh.
    //
    static function getClearWebhookId() as Lang.Boolean {
        return mClearWebhookId;
    }

    //! Unset the clear Webhook ID Boolean option supplied and the Webhook ID string as part of
    //! the Settings.
    //
    static function clearWebhookId() {
        mClearWebhookId = false;
        mWebhookId      = "";
        Properties.setValue("clear_webhook_id", mClearWebhookId);
        Properties.setValue("webhook_id", mWebhookId);
    }

}
