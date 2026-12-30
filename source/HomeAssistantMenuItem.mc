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

//! Generic menu item with an icon that optionally renders a Home Assistant Template.
//! With version 3.17, KostaMadorsky provided an efficient means to render menu items
//! without icons, and avoiding the awkwardnesses of dual inheritance. The effect of this
//! change is to allow the space for the type icon to be reclaimed for text via an
//! global application toggle option in the settings.
//!
//! The base class is a menu item with or without an icon, whichever is the default for the
//! device. When the setting is changed, the base class adds a menu item of the other kind to
//! an instance of this object. That does increase memory usage, but crucially avoids
//! consuming too much more memory for older 98k devices with the default setting.
//
class HomeAssistantMenuItem extends HomeAssistantBaseMenuItem {
    private var mTemplate as Lang.String?;

    //! Class Constructor
    //!
    //! @param label    Menu item label
    //! @param template Menu item template
    //! @param options  Menu item options to be passed on.
    //
    function initialize(
        label    as Lang.String or Lang.Symbol,
        template as Lang.String,
        options  as {
            :alignment as WatchUi.MenuItem.Alignment,
            :icon      as Graphics.BitmapType or WatchUi.Drawable or Lang.Symbol
        }?
    ) {
        HomeAssistantBaseMenuItem.initialize(label, options);
        mTemplate = template;
    }

    //! Returns the menu item providing the behaviour and state. Either the item passed in, or the item it is displayed
    //! in place of, which is its *identifier*, see `HomeAssistantBaseMenuItem.initialize()`.
    //!
    //! @param item The menu item in the menu
    //!
    //! @return The menu item providing the behaviour and state.
    //
    static function getDisplayedItem(item as WatchUi.MenuItem) as WatchUi.MenuItem {
        // `getId()` returns the `HomeAssistantMenuItem` passed as *identifier* when initialised
        var behind = item.getId();
        return (behind instanceof HomeAssistantMenuItem) ? behind : item;
    }

    //! Does this menu item use a template?
    //!
    //! @return True if the menu has a defined template else false.
    //
    function hasTemplate() as Lang.Boolean {
        return mTemplate != null;
    }

    //! Return the menu item's template.
    //!
    //! @return A string with the menu item's template definition (or null).
    //
    function getTemplate() as Lang.String? {
        return mTemplate;
    }

    //! Overrides `WatchUi.MenuItem.setSubLabel()` so that the sub label updates made by
    //! `updateState()`, here and in the subclasses, reach the menu item being displayed when
    //! that is not this one. This override effectively proxies the sub label update call and
    //! redirects to which ever menu item object is currently being displayed.
    //!
    //! @param subLabel The new sub label.
    //
    function setSubLabel(subLabel as Lang.String or Lang.ResourceId or Null) as Void {
        var displayed = getId() as WatchUi.MenuItem?;
        if (displayed == null) {
            HomeAssistantBaseMenuItem.setSubLabel(subLabel);
        } else {
            displayed.setSubLabel(subLabel);
        }
    }

    //! Update the menu item's sub label to display the template rendered by Home Assistant.
    //!
    //! @param data The rendered template (typically a string) to be placed in the sub label. This may
    //!             unusually be a number if the SDK interprets the JSON returned by Home Assistant as such.
    //
    function updateState(data as Lang.String or Lang.Dictionary or Lang.Number or Lang.Float or Null) as Void {
        if (data == null) {
            setSubLabel($.Rez.Strings.Empty);
        } else if(data instanceof Lang.String) {
            setSubLabel(data);
        } else if(data instanceof Lang.Number) {
            var d = data as Lang.Number;
            setSubLabel(d.format("%d"));
        } else if(data instanceof Lang.Float) {
            var f = data as Lang.Float;
            setSubLabel(f.format("%f"));
        } else if(data instanceof Lang.Dictionary) {
            // System.println("HomeAssistantMenuItem updateState() data = " + data);
            if (data.get("error") != null) {
                setSubLabel($.Rez.Strings.TemplateError);
            } else {
                setSubLabel($.Rez.Strings.PotentialError);
            }
        } else {
            // The template must return a Lang.String, Number or Float, or the item cannot be formatted locally without error.
            setSubLabel(WatchUi.loadResource($.Rez.Strings.TemplateError) as Lang.String);
        }
        WatchUi.requestUpdate();
    }

}
