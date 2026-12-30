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

using Toybox.Application;
using Toybox.Lang;
using Toybox.WatchUi;

//! MenuItems Factory class.
//
class HomeAssistantMenuItemFactory {

    private var mMenuItemOptions      as Lang.Dictionary;
    // The icons are created on first use, as each one delays the first menu.
    private var mTapTypeIcon          as WatchUi.Bitmap?;
    private var mGroupTypeIcon        as WatchUi.Bitmap?;
    private var mInfoTypeIcon         as WatchUi.Bitmap?;
    private var mNumericTypeIcon      as WatchUi.Bitmap?;
    private var mSelectTypeIcon       as WatchUi.Bitmap?;
    private var mLightTypeIcon        as WatchUi.Bitmap?;
    (:menuIcon)
    private var mToggleTypeIcon       as WatchUi.Bitmap?;
    private var mHomeAssistantService as HomeAssistantService;

    private static var instance;

    //! Class Constructor
    //
    private function initialize() {
        mMenuItemOptions = { :alignment => Settings.getMenuAlignment() };

        mHomeAssistantService = new HomeAssistantService();
    }

    //! Create the one and only instance of this class.
    //
    static function create() as HomeAssistantMenuItemFactory {
        if (instance == null) {
            instance = new HomeAssistantMenuItemFactory();
        }
        return instance;
    }

    //! Create the icon for a type of menu item.
    //!
    //! @param rezId The icon's resource.
    //!
    //! @return The icon.
    //
    (:noMenuIcon)
    private function createIcon(rezId as Lang.ResourceId) as WatchUi.Bitmap {
        return new WatchUi.Bitmap({
            :rezId => rezId,
            :locX  => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY  => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }

    //! Create the icon for a type of menu item, to be displayed by the round sub-window.
    //!
    //! @param rezId The icon's resource.
    //!
    //! @return The icon.
    //
    (:menuIcon)
    private function createIcon(rezId as Lang.ResourceId) as WatchUi.Bitmap {
        return new HomeAssistantMenuIcon(rezId);
    }

    //! Set the icon of a toggle menu item. The toggle menu item itself has no room for an icon, but the round
    //! sub-window displays it, instead of the menu's own icon.
    //!
    //! @param options   Menu item options to add the icon to.
    //! @param entity_id Home Assistant Entity ID
    //
    (:menuIcon)
    private function setToggleIcon(options as Lang.Dictionary, entity_id as Lang.String?) as Void {
        if (entity_id != null && entity_id.find("light.") == 0) {
            if (mLightTypeIcon == null) {
                mLightTypeIcon = createIcon($.Rez.Drawables.LightTypeIcon);
            }
            options[:icon] = mLightTypeIcon;
        } else {
            if (mToggleTypeIcon == null) {
                mToggleTypeIcon = createIcon($.Rez.Drawables.ToggleTypeIcon);
            }
            options[:icon] = mToggleTypeIcon;
        }
    }

    //! Leave the toggle menu item without an icon, for devices that cannot display it.
    //!
    //! @param options   Menu item options
    //! @param entity_id Home Assistant Entity ID
    //
    (:noMenuIcon)
    private function setToggleIcon(options as Lang.Dictionary, entity_id as Lang.String?) as Void {
    }

    //! Toggle menu item.
    //!
    //! @param label     Menu item label.
    //! @param entity_id Home Assistant Entity ID (optional)
    //! @param template  Template for Home Assistant to render (optional)
    //! @param options   Menu item options to be passed on, including both SDK and menu options, e.g. exit, confirm & pin.
    //
    function toggle(
        label     as Lang.String or Lang.Symbol,
        entity_id as Lang.String?,
        template  as Lang.String?,
        options   as {
            :exit    as Lang.Boolean,
            :confirm as Lang.Boolean,
            :pin     as Lang.Boolean
        }
    ) as WatchUi.MenuItem {
        var keys = mMenuItemOptions.keys();
        for (var i = 0; i < keys.size(); i++) {
            options[keys[i]] = mMenuItemOptions.get(keys[i]);
        }
        setToggleIcon(options, entity_id);
        return new HomeAssistantToggleMenuItem(
            label,
            template,
            { "entity_id" => entity_id },
            options,
            mHomeAssistantService
        );
    }

    //! Tap menu item.
    //!
    //! @param label     Menu item label.
    //! @param entity_id Home Assistant Entity ID (optional)
    //! @param template  Template for Home Assistant to render (optional)
    //! @param action    Action to run on Home Assistant (optional)
    //! @param data      Sourced from the menu JSON, this is the `data` field from the `tap_action` field.
    //! @param options   Menu item options to be passed on, including both SDK and menu options, e.g. exit, confirm & pin.
    //
    function tap(
        label     as Lang.String or Lang.Symbol,
        entity_id as Lang.String?,
        template  as Lang.String?,
        action    as Lang.String?,
        data      as Lang.Dictionary?,
        options   as {
            :exit    as Lang.Boolean,
            :confirm as Lang.Boolean,
            :pin     as Lang.Boolean
        }
    ) as WatchUi.MenuItem {
        if (entity_id != null) {
            if (data == null) {
                data = { "entity_id" => entity_id };
            } else {
                data["entity_id"] = entity_id;
            }
        }
        var keys = mMenuItemOptions.keys();
        for (var i = 0; i < keys.size(); i++) {
            options[keys[i]] = mMenuItemOptions.get(keys[i]);
        }
        if (action != null) {
            if (mTapTypeIcon == null) {
                mTapTypeIcon = createIcon($.Rez.Drawables.TapTypeIcon);
            }
            options.put(:icon, mTapTypeIcon);
            return new HomeAssistantTapMenuItem(
                label,
                template,
                action,
                data,
                options,
                mHomeAssistantService
            );
        } else {
            if (mInfoTypeIcon == null) {
                mInfoTypeIcon = createIcon($.Rez.Drawables.InfoTypeIcon);
            }
            options[:icon] = mInfoTypeIcon;
            return new HomeAssistantTapMenuItem(
                label,
                template,
                null,
                data,
                options,
                mHomeAssistantService
            );
        }
    }
    //! Numeric menu item.
    //!
    //! @param definition Items array from the JSON that defines this sub menu.
    //! @param template   Template for Home Assistant to render (optional)
    //
    function numeric(
        label     as Lang.String or Lang.Symbol,
        entity_id as Lang.String?,
        template  as Lang.String?,
        action    as Lang.String?,
        data      as Lang.Dictionary?,
        picker    as Lang.Dictionary,
        options   as {
            :exit    as Lang.Boolean,
            :confirm as Lang.Boolean,
            :pin     as Lang.Boolean,
            :icon    as WatchUi.Bitmap
        }
    ) as WatchUi.MenuItem {
        if (entity_id != null) {
            if (data == null) {
                data = { "entity_id" => entity_id };
            } else {
                data["entity_id"] = entity_id;
            }
        }
        var keys = mMenuItemOptions.keys();
        for (var i = 0; i < keys.size(); i++) {
            options[keys[i]] = mMenuItemOptions.get(keys[i]);
        }
        if (mNumericTypeIcon == null) {
            mNumericTypeIcon = createIcon($.Rez.Drawables.NumericTypeIcon);
        }
        options[:icon] = mNumericTypeIcon;
        return new HomeAssistantNumericMenuItem(
            label,
            template,
            action,
            data,
            picker,
            options,
            mHomeAssistantService
        );
    }
    //! Group menu item.
    //!
    //! @param definition Items array from the JSON that defines this sub menu.
    //! @param template   Template for Home Assistant to render (optional)
    //
    function group(
        definition as Lang.Dictionary,
        template   as Lang.String?
    ) as WatchUi.MenuItem {
        if (mGroupTypeIcon == null) {
            mGroupTypeIcon = createIcon($.Rez.Drawables.GroupTypeIcon);
        }
        return new HomeAssistantGroupMenuItem(
            definition,
            template,
            mGroupTypeIcon,
            mMenuItemOptions
        );
    }

    //! Select menu item.
    //!
    //! @param definition Items array from the JSON that defines this sub menu.
    //! @param entity_id  Home Assistant Entity ID (optional)
    //! @param template   Template for Home Assistant to render (optional)
    //! @param data       Sourced from the menu JSON, this is the `data` field from the `tap_action` field.
    //! @param tap_action The `tap_action` field from the menu JSON (optional), for its `action`, `data_attribute` and `options` list.
    //! @param options    Menu item options to be passed on, including both SDK and menu options, e.g. exit, confirm & pin.
    //!
    //! @return A `HomeAssistantSelectMenuItem` object.
    //
    (:selectView)
    function select(
        definition as Lang.Dictionary,
        entity_id  as Lang.String?,
        template   as Lang.String?,
        data       as Lang.Dictionary?,
        tap_action as Lang.Dictionary?,
        options    as {
            :exit    as Lang.Boolean,
            :confirm as Lang.Boolean,
            :pin     as Lang.Boolean
        }
    ) as WatchUi.MenuItem {
        if (entity_id != null) {
            if (data == null) {
                data = { "entity_id" => entity_id };
            } else {
                data["entity_id"] = entity_id;
            }
        }
        var selectAction     = null as Lang.String?;
        var dataAttribute    = "option";
        var labels           = [] as Lang.Array<Lang.String>;
        var values           = [] as Lang.Array<Lang.String>;
        if (tap_action != null) {
            var a = tap_action.get("action") as Lang.String?;
            if (a != null) {
                selectAction = a;
            }
            var dattr = tap_action.get("data_attribute") as Lang.String?;
            if (dattr != null) {
                dataAttribute = dattr;
            }
            var opts = tap_action.get("options") as Lang.Array?;
            if (opts != null) {
                for (var j = 0; j < opts.size(); j++) {
                    var opt = opts[j];
                    if (opt instanceof Lang.Dictionary) {
                        labels.add((opt as Lang.Dictionary).get("label") as Lang.String);
                        values.add((opt as Lang.Dictionary).get("value") as Lang.String);
                    } else if (opt instanceof Lang.String) {
                        labels.add(opt as Lang.String);
                        values.add(opt as Lang.String);
                    }
                }
            }
        }
        if (selectAction == null && entity_id != null) {
            if (entity_id.substring(0, entity_id.find(".")).equals("input_select")) {
                selectAction = "input_select.select_option";
            } else {
                selectAction = "select.select_option";
            }
        }
        var keys = mMenuItemOptions.keys();
        for (var i = 0; i < keys.size(); i++) {
            options[keys[i]] = mMenuItemOptions.get(keys[i]);
        }
        if (mSelectTypeIcon == null) {
            mSelectTypeIcon = createIcon($.Rez.Drawables.SelectTypeIcon);
        }
        options[:icon] = mSelectTypeIcon;
        return new HomeAssistantSelectMenuItem(
            definition.get("name") as Lang.String,
            template,
            selectAction,
            data,
            dataAttribute,
            labels,
            values,
            options,
            mHomeAssistantService
        );
    }

    //! Light controller menu item.
    //!
    //! @param label      Menu item label.
    //! @param entity_id  Home Assistant light Entity ID.
    //! @param template   Template for Home Assistant to render (optional)
    //! @param data       Sourced from the menu JSON, this is the `data` field from the `tap_action` field,
    //!                   fixed extras for `light.turn_on` such as `transition`.
    //! @param tap_action The `tap_action` field from the menu JSON (optional), for its `controls` list.
    //
    (:lightView)
    function light(
        label      as Lang.String or Lang.Symbol,
        entity_id  as Lang.String?,
        template   as Lang.String?,
        data       as Lang.Dictionary?,
        tap_action as Lang.Dictionary?
    ) as WatchUi.MenuItem {
        if (data == null) {
            data = { "entity_id" => entity_id };
        } else {
            data["entity_id"] = entity_id;
        }
        // The arcs to show, one bit per HomeAssistantLightView.scCtrl* value. By default
        // all of them, as far as the light supports them.
        var controls = (1 << HomeAssistantLightView.scCtrlBright) |
                       (1 << HomeAssistantLightView.scCtrlColour) |
                       (1 << HomeAssistantLightView.scCtrlSat)    |
                       (1 << HomeAssistantLightView.scCtrlTemp);
        var list = (tap_action != null) ? tap_action.get("controls") as Lang.Array? : null;
        if (list != null) {
            var names = ["brightness", "colour", "temperature", "saturation"];
            controls  = 0;
            for (var i = 0; i < list.size(); i++) {
                var j = names.indexOf(list[i]);
                if (j >= 0) {
                    controls |= 1 << j;
                }
            }
        }
        if (mLightTypeIcon == null) {
            mLightTypeIcon = createIcon($.Rez.Drawables.LightTypeIcon);
        }
        var options = {};
        var keys = mMenuItemOptions.keys();
        for (var i = 0; i < keys.size(); i++) {
            options[keys[i]] = mMenuItemOptions.get(keys[i]);
        }
        options[:icon] = mLightTypeIcon;
        return new HomeAssistantLightMenuItem(
            label,
            template,
            data,
            controls,
            options
        );
    }
}
