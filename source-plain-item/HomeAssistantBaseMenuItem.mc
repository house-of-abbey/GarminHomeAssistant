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

//! The base class of `HomeAssistantMenuItem` for the devices that hide the type icons by default,
//! i.e. the monochrome ones. All other devices have their own version in "source-icon-item".
//
class HomeAssistantBaseMenuItem extends WatchUi.MenuItem {

    //! Class Constructor
    //!
    //! A plain `WatchUi.MenuItem` cannot show an icon in front of its text. So when the type icons
    //! are shown, a `WatchUi.IconMenuItem` is displayed in place of this menu item. Each is the
    //! other's identifier, see `HomeAssistantView.addItem()` and
    //! `HomeAssistantMenuItem.getDisplayedItem()`.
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
        WatchUi.MenuItem.initialize(
            label,
            null,
            /* identifier: */ Settings.isShowTypeIcons() ? new WatchUi.IconMenuItem(label, null, self, options[:icon], options) : null,
            // options[:icon] is for the round sub-window, the devices without one ignore it.
            options
        );
    }

}
