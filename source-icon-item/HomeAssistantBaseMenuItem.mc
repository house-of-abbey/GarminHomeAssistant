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

//! The base class of `HomeAssistantMenuItem` for the devices that show the type icons by default.
//! The devices that hide them have their own version in "source-plain-item".
//
class HomeAssistantBaseMenuItem extends WatchUi.IconMenuItem {

    //! Class Constructor
    //!
    //! A `WatchUi.IconMenuItem` always reserves space for its icon, even an empty one, and cannot be
    //! created without one. So when the type icons are hidden, a plain `WatchUi.MenuItem` is
    //! displayed in place of this menu item. Each is the other's identifier, see
    //! `HomeAssistantView.addItem()` and `HomeAssistantMenuItem.getDisplayedItem()`.
    //!
    //! @param label   Menu item label
    //! @param options Menu item options to be passed on.
    //
    function initialize(
        label   as Lang.String or Lang.Symbol,
        options as {
            :alignment as WatchUi.MenuItem.Alignment,
            :icon      as Graphics.BitmapType or WatchUi.Drawable or Lang.Symbol
        }?
    ) {
        WatchUi.IconMenuItem.initialize(
            label,
            null,
            // options[:icon] will just be ignored, no need to create a new Lang.Dictionary.
            /* identifier: */ Settings.isShowTypeIcons() ? null : new WatchUi.MenuItem(label, null, self, options),
            options[:icon],
            options
        );
    }

}
