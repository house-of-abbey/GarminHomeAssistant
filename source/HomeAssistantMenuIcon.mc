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

using Toybox.Graphics;
using Toybox.Lang;
using Toybox.WatchUi;

//! The icon of a menu item on a device with a round sub-window. The sub-window displays the icon of the
//! selected item, but the item itself also reserves a small area for it.
//
(:menuIcon)
class HomeAssistantMenuIcon extends WatchUi.Bitmap {

    //! Class Constructor
    //!
    //! @param rezId The icon's resource.
    //
    function initialize(rezId as Lang.ResourceId) {
        WatchUi.Bitmap.initialize({
            :rezId => rezId,
            :locX  => WatchUi.LAYOUT_HALIGN_CENTER,
            :locY  => WatchUi.LAYOUT_VALIGN_CENTER
        });
    }

    //! Draw the icon in the sub-window, but not in the area of the menu item, where it does not fit.
    //!
    //! @param dc Device context
    //
    function draw(dc as Graphics.Dc) as Void {
        if (dc.getHeight() >= height) {
            // The background is white once the title of the menu has scrolled away.
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            WatchUi.Bitmap.draw(dc);
        }
    }
}
