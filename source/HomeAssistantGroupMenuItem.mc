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

//! Menu button with an icon that opens a sub-menu, i.e. group, and optionally renders
//! a Home Assistant Template.
//
class HomeAssistantGroupMenuItem extends HomeAssistantMenuItem {
    private var mDefinition as Lang.Dictionary?; // Until the submenu is created
    private var mMenu       as HomeAssistantView?;

    //! Class Constructor
    //
    function initialize(
        definition as Lang.Dictionary,
        template   as Lang.String,
        icon       as WatchUi.Drawable,
        options    as {
            :alignment as WatchUi.MenuItem.Alignment
        }?
    ) {
        // Copy rather than add the icon to 'options', which is shared by all the menu
        // items and would otherwise give them all this icon.
        var opts = { :icon => icon };
        if (options != null) {
            opts[:alignment] = options[:alignment];
        }
        HomeAssistantMenuItem.initialize(
            definition.get("name") as Lang.String,
            template,
            opts
        );

        mDefinition = definition;
    }

    //! Return the submenu for this group menu item. It is created on first use, so that the application does
    //! not have to create all of the menus before it can display the first one.
    //
    function getMenuView() as HomeAssistantView {
        if (mMenu == null) {
            mMenu       = new HomeAssistantView(mDefinition, null);
            mDefinition = null;
        }
        return mMenu;
    }

}
