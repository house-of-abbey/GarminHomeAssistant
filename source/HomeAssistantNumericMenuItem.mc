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
using Toybox.WatchUi;
using Toybox.Graphics;

//! Menu button with an icon that opens a sub-menu, i.e. group, and optionally renders
//! a Home Assistant Template.
//
class HomeAssistantNumericMenuItem extends HomeAssistantMenuItem {
    private var mHomeAssistantService as HomeAssistantService?;
    private var mAction               as Lang.String?;
    private var mConfirm              as Lang.Boolean or Lang.String or Null;
    private var mExit                 as Lang.Boolean;
    private var mPin                  as Lang.Boolean;
    private var mData                 as Lang.Dictionary?;
    private var mPicker               as Lang.Dictionary?;
    private var mValue                as Lang.Number or Lang.Float = 0;
    private var mFormatString         as Lang.String = "%d";

    //! Class Constructor
    //!
    //! @param label     Menu item label.
    //! @param template  Menu item template.
    //! @param action    Menu item action.
    //! @param data      Data to supply to the action call.
    //! @param exit      Should the action call complete and then exit?
    //! @param confirm   Should the action call be confirmed to avoid accidental invocation?
    //! @param pin       Should the action call be protected with a PIN for some low level of security?
    //! @param icon      Icon to use for the menu item.
    //! @param options   Menu item options to be passed on, including both SDK and menu options, e.g. exit, confirm & pin.
    //! @param haService Shared Home Assistant service object that will perform the required call. Only
    //!                  one of these objects is created for all menu items to re-use.
    //
    function initialize(
        label     as Lang.String or Lang.Symbol,
        template  as Lang.String,
        action    as Lang.String?,
        data      as Lang.Dictionary?,
        picker    as Lang.Dictionary,
        options   as {
            :alignment as WatchUi.MenuItem.Alignment,
            :icon      as Graphics.BitmapType or WatchUi.Drawable or Lang.Symbol,
            :exit      as Lang.Boolean,
            :confirm   as Lang.Boolean,
            :pin       as Lang.Boolean
        }?,
        haService as HomeAssistantService
    ) {
        mAction               = action;
        mData                 = data;
        mPicker               = picker;
        mExit                 = options[:exit];
        mConfirm              = options[:confirm];
        mPin                  = options[:pin];
        mLabel                = label;
        mHomeAssistantService = haService;

        HomeAssistantMenuItem.initialize(
            label,
            template,
            {
                :alignment => options[:alignment],
                :icon      => options[:icon]
            }
        );

        if (picker != null) {
            var s = picker["step"];
            if (s != null) {
                var step = s.toFloat() as Lang.Float;
                var dp = 0;
                while (step < 1.0) {
                    step *= 10;
                    dp++;
                    // Assigned inside the loop and in each iteration to avoid clobbering the default '%d'.
                    mFormatString = "%." + dp.toString() + "f";
                }
            }
        }
    }


    //! Call a Home Assistant action only after checks have been done for confirmation or PIN entry.
    //
    function callAction() as Void {
        if (mPin && ($ has :HomeAssistantPinConfirmationView) && ($ has :HomeAssistantPinConfirmationDelegate)) {
            var pin = Settings.getPin();
            if (pin != null) {
                var pinConfirmationView = new HomeAssistantPinConfirmationView();
                WatchUi.pushView(
                    pinConfirmationView,
                    new HomeAssistantPinConfirmationDelegate({
                        :callback => method(:onConfirm),
                        :pin      => pin,
                        :state    => false,
                        :view     => pinConfirmationView,
                    }),
                    WatchUi.SLIDE_IMMEDIATE
                );
            }
        } else if (mConfirm) {
            if ((! System.getDeviceSettings().phoneConnected ||
                 ! System.getDeviceSettings().connectionAvailable) &&
                Settings.getWifiLteExecutionEnabled()) {
                var dialogMsg = WatchUi.loadResource($.Rez.Strings.WifiLtePrompt) as Lang.String;
                var dialog = new WatchUi.Confirmation(dialogMsg);
                WatchUi.pushView(
                    dialog,
                    new WifiLteExecutionConfirmDelegate({
                        :type   => "action",
                        :action => mAction,
                        :data   => mData,
                        :exit   => mExit,
                    }, dialog),
                    WatchUi.SLIDE_LEFT
                );
            } else {
                var view;
                if (mConfirm instanceof Lang.String) {
                    view = new HomeAssistantConfirmation(mConfirm as Lang.String?);
                } else {
                    view = new HomeAssistantConfirmation(null);
                }
                WatchUi.pushView(
                    view,
                    new HomeAssistantConfirmationDelegate({
                        :callback         => method(:onConfirm),
                        :confirmationView => view,
                        :state            => false,
                    }),
                    WatchUi.SLIDE_IMMEDIATE
                );
            }
        } else {
            onConfirm(false);
        }
    }

    //! Callback function after the menu items selection has been (optionally) confirmed.
    //!
    //! @param b Ignored. It is included in order to match the expected function prototype of the
    //!          callback method.
    //
    function onConfirm(b as Lang.Boolean) as Void {
        var dataAttribute = mPicker["data_attribute"] as Lang.String?;
        var entity_id     = null                      as Lang.String?;
        if (mData != null) {
            entity_id = mData["entity_id"] as Lang.String?;
        }

        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        WatchUi.requestUpdate();
        if (dataAttribute == null or entity_id == null) {
            // Return without service call if no data attribute or entity ID is set to avoid crash.
            return;
        }
        if (mAction != null) {
            var data = {} as Lang.Dictionary;
            if (mData != null) {
                var keys = mData.keys();
                for (var i = 0; i < keys.size(); i++) {
                    data[keys[i]] = mData[keys[i]];
                }
            }
            data["entity_id"] = entity_id.toString();
            data[dataAttribute.toString()] = mValue;
            mHomeAssistantService.call(
                mAction,
                data,
                mExit,
                true
            );
        }
    }

    //! Return a numeric menu item's fetch state template.
    //!
    //! @return A string with the menu item's template definition (or null).
    //
    function getNumericTemplate() as Lang.String? {
        var entity_id = mData["entity_id"]   as Lang.String?;
        var attribute = mPicker["attribute"] as Lang.String?;

        if (entity_id == null) {
            return null;
        } else {
            if (attribute == null) {
                return "{{states('" + entity_id.toString() + "')}}";
            } else {
                return "{{state_attr('" + entity_id.toString() + "','" + attribute + "')}}";
            }
        }
    }

    //! Update the menu item's sub label to display the template rendered by Home Assistant.
    //!
    //! @param data The rendered template (typically a string) to be placed in the sub label. This may
    //!             unusually be a number if the SDK interprets the JSON returned by Home Assistant as such.
    //
    public function updateState(data as Lang.String or Lang.Dictionary or Lang.Number or Lang.Float or Null) as Void {
        if (data == null) {
            setSubLabel($.Rez.Strings.Empty);
        } else if(data instanceof Lang.Float) {
            var f = data as Lang.Float;
            setSubLabel(f.format(mFormatString));
        } else if(data instanceof Lang.Number) {
            var f = data.toFloat() as Lang.Float;
            setSubLabel(f.format(mFormatString));
        } else if (data instanceof Lang.String) {
            // This should not happen
            setSubLabel(data);
        } else {
            // The template must return a Float on Numeric value, or the item cannot be formatted locally without error.
            setSubLabel(WatchUi.loadResource($.Rez.Strings.TemplateError) as Lang.String);
        }
        WatchUi.requestUpdate();
    }

    //! Set the Picker's value. Needed to set new value via the Action call
    //!
    //! @param value New value to set.
    //
    public function setValue(value as Lang.Number or Lang.Float) as Void {
        mValue = value;
    }

    //! Get the Picker's value.
    //!
    //! Needed to set new value via the Action call
    //
    public function getValue() as Lang.Number or Lang.Float {
        return mValue;
    }

    //! Get the original 'data' field supplied by the JSON menu.
    //!
    //! @return Dictionary containing the 'data' field.
    //
    public function getData() as Lang.Dictionary {
        return mData;
    }

    // Get the original 'picker' field supplied by the JSON menu.
    //!
    //! @return Dictionary containing the 'picker' field.
    //
    public function getPicker() as Lang.Dictionary {
        return mPicker;
    }
}
