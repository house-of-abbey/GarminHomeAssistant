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

using Toybox.Communications;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.WatchUi;

//! Menu item for a Home Assistant light that opens a single page controller,
//! `HomeAssistantLightView`, for power, brightness, colour and colour temperature.
//!
//! This class is the model: it holds the light's state as last reported by Home
//! Assistant, accepts local changes from the controller, and sends them in one
//! action call when `flush()` is called.
//
(:lightView)
class HomeAssistantLightMenuItem extends HomeAssistantMenuItem {
    //! Ignore state reported by Home Assistant for this long after a local change, so
    //! that a poll that crossed with our action call does not make the controls jump back.
    private static const scLocalHoldMs = 4000;

    private var mData        as Lang.Dictionary;
    // State
    private var mState       as Lang.String  = "";
    private var mIsOn        as Lang.Boolean = false;
    private var mBrightness  as Lang.Number  = 100; // Percent
    private var mHue         as Lang.Number  = 0;   // Degrees
    private var mSaturation  as Lang.Number  = 100; // Percent
    private var mKelvin      as Lang.Number  = 4000;
    private var mIsTempMode  as Lang.Boolean = false;
    // Capabilities, assumed present until Home Assistant says otherwise.
    private var mHasColour   as Lang.Boolean = true;
    private var mHasTemp     as Lang.Boolean = true;
    private var mHasBright   as Lang.Boolean = true;
    private var mMinKelvin   as Lang.Number  = 2000;
    private var mMaxKelvin   as Lang.Number  = 6500;
    // The arcs asked for, one bit per HomeAssistantLightView.CTRL_* value.
    private var mControls    as Lang.Number;
    // Local changes not yet sent
    private var mDirtyPower  as Lang.Boolean = false;
    private var mDirtyBright as Lang.Boolean = false;
    private var mDirtyColour as Lang.Boolean = false;
    private var mLastLocal   as Lang.Number  = -scLocalHoldMs;
    // The state before the last tap, kept so that tap can be undone, see saveUndo().
    private var mUndo        as Lang.Array<Lang.Number or Lang.Boolean>?;

    //! Class Constructor
    //!
    //! @param label    Menu item label.
    //! @param template Menu item template (optional).
    //! @param data     Action data, including `entity_id` and any fixed extras for `light.turn_on`.
    //! @param controls The arcs to show, one bit per `HomeAssistantLightView.CTRL_*` value.
    //! @param options  Menu item options, `:alignment` and `:icon`.
    //
    function initialize(
        label    as Lang.String or Lang.Symbol,
        template as Lang.String?,
        data     as Lang.Dictionary,
        controls as Lang.Number,
        options  as {
            :alignment as WatchUi.MenuItem.Alignment,
            :icon      as Graphics.BitmapType or WatchUi.Drawable or Lang.Symbol
        }?
    ) {
        mData     = data;
        mControls = controls;
        HomeAssistantMenuItem.initialize(
            label,
            template,
            {
                :alignment => options[:alignment],
                :icon      => options[:icon]
            }
        );
    }

    // -- Read access for the controller ---------------------------------------------

    function isOn()          as Lang.Boolean { return mIsOn; }
    function getBrightness() as Lang.Number  { return mBrightness; }
    function getHue()        as Lang.Number  { return mHue; }
    function getSaturation() as Lang.Number  { return mSaturation; }
    function getControls()   as Lang.Number  { return mControls; }
    function getKelvin()     as Lang.Number  { return mKelvin; }
    function isTempMode()    as Lang.Boolean { return mIsTempMode; }
    function hasColour()     as Lang.Boolean { return mHasColour; }
    function hasTemp()       as Lang.Boolean { return mHasTemp; }
    function hasBrightness() as Lang.Boolean { return mHasBright; }
    function getMinKelvin()  as Lang.Number  { return mMinKelvin; }
    function getMaxKelvin()  as Lang.Number  { return mMaxKelvin; }

    //! Are there local changes waiting to be sent?
    //
    function isDirty() as Lang.Boolean {
        return mDirtyPower || mDirtyBright || mDirtyColour;
    }

    // -- Local changes from the controller ------------------------------------------

    //! Turn the light on or off.
    //
    function setPower(on as Lang.Boolean) as Void {
        mIsOn       = on;
        mDirtyPower = true;
        if (!on) {
            // Turning off supersedes any other pending change.
            mDirtyBright = false;
            mDirtyColour = false;
        }
        touched();
    }

    //! Set the brightness in percent. Also turns the light on.
    //
    function setBrightness(pct as Lang.Number) as Void {
        mBrightness  = pct;
        mDirtyBright = true;
        turnedOn();
    }

    //! Set the hue in degrees at full saturation. Also turns the light on.
    //
    function setHue(h as Lang.Number) as Void {
        mHue         = h;
        mIsTempMode  = false;
        mDirtyColour = true;
        turnedOn();
    }

    //! Set the saturation in percent, 0 is white. Also turns the light on.
    //
    function setSaturation(sat as Lang.Number) as Void {
        mSaturation  = sat;
        mIsTempMode  = false;
        mDirtyColour = true;
        turnedOn();
    }

    //! Set the colour temperature in Kelvin. Also turns the light on.
    //
    function setKelvin(k as Lang.Number) as Void {
        mKelvin      = k;
        mIsTempMode  = true;
        mDirtyColour = true;
        turnedOn();
    }

    //! Remember the current state, so the next change can be undone with undo().
    //
    function saveUndo() as Void {
        mUndo = [mIsOn, mBrightness, mHue, mSaturation, mKelvin, mIsTempMode,
                 mDirtyPower, mDirtyBright, mDirtyColour];
    }

    //! Restore the state remembered by saveUndo(), including whether it still needs
    //! sending, so a change that was never wanted is never sent.
    //
    function undo() as Void {
        var u = mUndo;
        if (u != null) {
            mIsOn        = u[0] as Lang.Boolean;
            mBrightness  = u[1] as Lang.Number;
            mHue         = u[2] as Lang.Number;
            mSaturation  = u[3] as Lang.Number;
            mKelvin      = u[4] as Lang.Number;
            mIsTempMode  = u[5] as Lang.Boolean;
            mDirtyPower  = u[6] as Lang.Boolean;
            mDirtyBright = u[7] as Lang.Boolean;
            mDirtyColour = u[8] as Lang.Boolean;
            mUndo        = null;
            updateSubLabel();
        }
    }

    //! Any attribute change implies `light.turn_on`.
    //
    private function turnedOn() as Void {
        if (!mIsOn) {
            mIsOn       = true;
            mDirtyPower = true;
        }
        touched();
    }

    private function touched() as Void {
        mLastLocal = System.getTimer();
        updateSubLabel();
    }

    // -- Home Assistant --------------------------------------------------------------

    //! Create a Home Assistant template that renders the light's state, capabilities
    //! and colour temperature range as one compact '|' separated string:
    //!
    //! `state|brightness%|hue|saturation|kelvin|color_mode|caps|min_kelvin|max_kelvin`
    //!
    //! where caps contains 'c' for colour, 't' for colour temperature and 'b' for brightness.
    //!
    //! @return The template string.
    //
    function getLightTemplate() as Lang.String {
        var e = "state_attr('" + mData["entity_id"] + "','";
        return
            "{% set m=" + e + "supported_color_modes') or [] %}" +
            "{{states('" + mData["entity_id"] + "')}}|" +
            "{{((" + e + "brightness') or 0)/2.55)|round|int}}|" +
            "{{(" + e + "hs_color') or [-1])[0]|int}}|" +
            "{{(" + e + "hs_color') or [0,-1])[1]|int}}|" +
            "{{" + e + "color_temp_kelvin')|int(0)}}|" +
            "{{" + e + "color_mode')}}|" +
            "{{'c' if m|select('in',['hs','xy','rgb','rgbw','rgbww'])|list|count else ''}}" +
            "{{'t' if 'color_temp' in m else ''}}" +
            "{{'b' if m|reject('eq','onoff')|list|count else ''}}|" +
            "{{" + e + "min_color_temp_kelvin')|int(0)}}|" +
            "{{" + e + "max_color_temp_kelvin')|int(0)}}";
    }

    //! Update from the rendered `getLightTemplate()`.
    //!
    //! @param data The rendered template, expected to be a String.
    //
    function updateLight(data as Lang.Object?) as Void {
        if (!(data instanceof Lang.String)) {
            return;
        }
        var f = split(data as Lang.String);
        if (f.size() < 9) {
            return;
        }
        // Capabilities and range are not changed locally, so always accept them.
        var caps   = f[6];
        mHasColour = caps.find("c") != null;
        mHasTemp   = caps.find("t") != null;
        mHasBright = caps.find("b") != null;
        var minK   = f[7].toNumber();
        var maxK   = f[8].toNumber();
        if (minK != null && maxK != null && minK > 0 && maxK > minK) {
            mMinKelvin = minK;
            mMaxKelvin = maxK;
        }

        // Do not overwrite the user's changes with stale state.
        if (isDirty() || (System.getTimer() - mLastLocal) < scLocalHoldMs) {
            return;
        }
        mState = f[0];
        mIsOn  = mState.equals("on");
        // Attributes are absent while the light is off, so keep the last known values.
        if (mIsOn) {
            var b = f[1].toNumber();
            if (b != null && b > 0) {
                mBrightness = b;
            }
            var h = f[2].toNumber();
            if (h != null && h >= 0) {
                mHue = h;
            }
            var sat = f[3].toNumber();
            if (sat != null && sat >= 0) {
                mSaturation = sat;
            }
            var k = f[4].toNumber();
            if (k != null && k > 0) {
                mKelvin = k;
            }
            mIsTempMode = f[5].equals("color_temp") || !mHasColour;
        }
        updateSubLabel();
        WatchUi.requestUpdate();
    }

    //! Show the state on the menu item when there is no user supplied template.
    //
    private function updateSubLabel() as Void {
        if (getTemplate() == null) {
            if (mIsOn && mHasBright) {
                setSubLabel(mBrightness.format("%d") + "%");
            } else if (mIsOn) {
                setSubLabel("on");
            } else if (mState.length() > 0) {
                setSubLabel(mState);
            }
        }
    }

    //! Send all pending local changes to Home Assistant in a single action call.
    //
    function flush() as Void {
        if (!isDirty()) {
            return;
        }
        var service;
        var data = {} as Lang.Dictionary;
        if (!mIsOn) {
            service = "turn_off";
            data["entity_id"] = mData["entity_id"];
        } else {
            service = "turn_on";
            // Includes 'entity_id' and any fixed extras, e.g. 'transition'.
            var keys = mData.keys();
            for (var i = 0; i < keys.size(); i++) {
                data[keys[i]] = mData[keys[i]];
            }
            if (mDirtyBright) {
                data["brightness_pct"] = mBrightness;
            }
            if (mDirtyColour) {
                if (mIsTempMode) {
                    data["color_temp_kelvin"] = mKelvin;
                } else {
                    data["hs_color"] = [mHue, mSaturation];
                }
            }
        }
        mDirtyPower  = false;
        mDirtyBright = false;
        mDirtyColour = false;
        mLastLocal   = System.getTimer();

        var settings = System.getDeviceSettings();
        if (!settings.phoneConnected) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
        } else if (!settings.connectionAvailable) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoInternet) as Lang.String);
        } else {
            // A quiet call: no toast or vibration, as the controller shows the result.
            Communications.makeWebRequest(
                Settings.getApiUrl() + "/services/light/" + service,
                data,
                {
                    :method       => Communications.HTTP_REQUEST_METHOD_POST,
                    :headers      => Settings.augmentHttpHeaders({
                        "Content-Type"  => Communications.REQUEST_CONTENT_TYPE_JSON,
                        "Authorization" => "Bearer " + Settings.getApiKey()
                    }),
                    :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
                },
                method(:onReturnFlush)
            );
        }
    }

    //! Callback after the action call made by `flush()`.
    //
    function onReturnFlush(
        responseCode as Lang.Number,
        data         as Null or Lang.Dictionary or Lang.String
    ) as Void {
        if (responseCode == 200) {
            return;
        } else if (responseCode == Communications.BLE_HOST_TIMEOUT ||
                   responseCode == Communications.BLE_CONNECTION_UNAVAILABLE) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoPhone) as Lang.String);
        } else if (responseCode == Communications.BLE_QUEUE_FULL) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiFlood) as Lang.String);
        } else if (responseCode == Communications.NETWORK_REQUEST_TIMED_OUT) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.NoResponse) as Lang.String);
        } else if (responseCode == 404) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.ApiUrlNotFound) as Lang.String);
        } else if (responseCode != Communications.NETWORK_RESPONSE_OUT_OF_MEMORY) {
            ErrorView.show(WatchUi.loadResource($.Rez.Strings.UnhandledHttpErr) as Lang.String + responseCode);
        }
    }

    //! Split a string on '|'.
    //
    private static function split(s as Lang.String) as Lang.Array<Lang.String> {
        var out = [] as Lang.Array<Lang.String>;
        var i   = s.find("|");
        while (i != null) {
            out.add(s.substring(0, i) as Lang.String);
            s = s.substring(i + 1, s.length()) as Lang.String;
            i = s.find("|");
        }
        out.add(s);
        return out;
    }
}
