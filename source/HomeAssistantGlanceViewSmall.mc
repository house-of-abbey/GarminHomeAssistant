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

//! Glance view for devices with a small monochrome display and only 32 kB of memory for a glance. It
//! replaces the one in `HomeAssistantGlanceView.mc`.
//!
//! <pre>
//! title            value
//! ||||||||||||| bar | | |
//! content
//! </pre>
//!
//! All of these are templates in the menu's "glance" section, of which only "content" is required.
//
(:glance, :smallGlance)
class HomeAssistantGlanceView extends WatchUi.GlanceView {
    //! Fields of the menu's "glance" section with a template to render.
    static const scFields as Lang.Array<Lang.String> = ["title", "value", "bar", "content"];

    private static const scFont      = Graphics.FONT_XTINY;
    //! Height of the bar in pixels.
    private static const scBarHeight = 7;
    //! Space above and below the bar in pixels.
    private static const scBarMargin = 4;
    //! Minimum space between the title and the value in pixels.
    private static const scValueGap  = 5;

    private var mApp as HomeAssistantApp;

    //! Class Constructor
    //
    function initialize(app as HomeAssistantApp) {
        GlanceView.initialize();
        mApp = app;
    }

    //! Update the view with the latest rendered templates. The API status is displayed instead until
    //! there are any, or while the API is unavailable as there is no colour to indicate that.
    //!
    //! @param dc Device context
    //
    function onUpdate(dc as Graphics.Dc) as Void {
        var fields = mApp.getGlanceTexts();
        if (fields == null || mApp.getApiStatus().equals(WatchUi.loadResource($.Rez.Strings.Unavailable))) {
            fields = { "content" => mApp.getApiStatus() };
        }
        var w       = dc.getWidth();
        var lineH   = dc.getFontHeight(scFont);
        var percent = toPercent(fields["bar"]);
        var barH    = (percent == null) ? 0 : scBarHeight + 2 * scBarMargin;
        var y       = (dc.getHeight() - 2 * lineH - barH) / 2;
        var value   = fitText(fields["value"], w / 2, lineH);
        var title   = fields["title"];
        if (title == null) {
            title = WatchUi.loadResource($.Rez.Strings.AppName);
        }
        title       = fitText(title, w - dc.getTextWidthInPixels(value, scFont) - scValueGap, lineH);

        GlanceView.onUpdate(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.clear();
        dc.drawText(0, y, scFont, title, Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(w, y, scFont, value, Graphics.TEXT_JUSTIFY_RIGHT);
        if (percent != null) {
            drawBar(dc, y + lineH + scBarMargin, percent);
        }
        dc.drawText(0, y + lineH + barH, scFont, fitText(fields["content"], w, lineH), Graphics.TEXT_JUSTIFY_LEFT);
    }

    //! Draw a horizontal bar over the full width.
    //!
    //! @param dc      Device context
    //! @param y       Top of the bar in pixels.
    //! @param percent The filled part, 0 to 100.
    //
    private function drawBar(dc as Graphics.Dc, y as Lang.Number, percent as Lang.Float) as Void {
        var w     = dc.getWidth();
        var fillW = (w * percent / 100 + 0.5).toNumber();
        dc.fillRectangle(0, y, fillW, scBarHeight);
        // There is no grey, so the remainder is hatched.
        for (var x = fillW + 2; x < w; x += 3) {
            dc.fillRectangle(x, y, 1, scBarHeight);
        }
    }

    //! Convert a rendered template to a percentage.
    //!
    //! @param value Home Assistant renders to a number if possible, otherwise to e.g. a string.
    //!
    //! @return The percentage limited to 0 to 100, or `null` if it is not a number.
    //
    static function toPercent(value as Lang.Object?) as Lang.Float? {
        if (!(value instanceof Lang.Number || value instanceof Lang.Float || value instanceof Lang.String)) {
            return null;
        }
        var percent = value.toFloat();
        if (percent == null) {
            return null;
        }
        return (percent < 0) ? 0.0 : (percent > 100) ? 100.0 : percent;
    }

    //! Convert a rendered template to a text, truncated to the space available.
    //!
    //! @param value  Rendered template, which is a dictionary with an error message if it failed.
    //! @param width  The width available in pixels.
    //! @param height The height of a line in pixels.
    //!
    //! @return The text to draw, empty if there is none.
    //
    static function fitText(
        value  as Lang.Object?,
        width  as Lang.Number,
        height as Lang.Number
    ) as Lang.String {
        if (value instanceof Lang.Dictionary) {
            value = value["error"];
        } else if (value instanceof Lang.Float) {
            value = value.format("%.1f");
        }
        var text = (value == null) ? null : Graphics.fitTextToArea(value.toString(), scFont, width, height, true);
        return (text == null) ? "" : text;
    }
}
