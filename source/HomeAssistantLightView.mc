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
using Toybox.Math;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

//! A single page light controller.
//!
//! The ring around the screen is split into up to three arcs, for the controls the
//! light supports and the menu item asks for: brightness, colour (hue) and saturation,
//! or brightness and white (colour temperature) on a light without colour. A light
//! with both gets the whites at the end of the colour arc. The centre disc is the
//! power button, filled with the light's current colour.
//!
//! Everything is drawn procedurally, so no bitmap resources are used. Changes are
//! applied live: each change restarts a short timer, and when it expires all
//! changes are sent in one action call. Leaving the page sends anything still pending.
//
(:lightView)
class HomeAssistantLightView extends WatchUi.View {
    // Controls
    static const scCtrlBright = 0;
    static const scCtrlColour = 1;
    static const scCtrlTemp   = 2;
    static const scCtrlSat    = 3;
    // Not a menu option: one arc of hues followed by whites, used in place of separate
    // colour and white arcs on a light that has both. A light is in colour or white
    // mode, never both, so separate arcs would waste space.
    static const scCtrlMixed  = 4;
    // hitTest() results that are not arc positions
    static const scHitNone    = -1;
    static const scHitPower   = -2;
    // Focus value for the power button
    static const scFocusPower = -1;
    // A tap this soon before leaving the view is undone, see HomeAssistantLightDelegate.leave().
    // Must be shorter than scDebounceMs, so the tap has not been sent yet.
    static const scUndoMs     = 500;

    private static const scBrightSteps = 10;  // 10% to 100%
    private static const scHueSteps    = 12;  // 30 degree steps
    private static const scSatSteps    = 6;   // 0% (white) to 100% in 20% steps
    private static const scKelvinStep  = 500;
    private static const scMaxTemps    = 12;
    private static const scMixedWhites = 5;   // Whites at the end of the mixed arc
    private static const scGapDeg      = 12.0;
    private static const scDebounceMs  = 600;

    private var mItem     as HomeAssistantLightMenuItem;
    private var mTimer    as Timer.Timer?;
    // The controls shown, rebuilt on each update as capabilities may arrive late.
    private var mControls as Lang.Array<Lang.Number> = [];
    // Index into mControls, or scFocusPower.
    private var mFocus    as Lang.Number = 0;
    // Index into mControls of the arc being dragged, or -1.
    private var mDragCtrl as Lang.Number = -1;
    // Geometry, calculated in onLayout()
    private var mCx       as Lang.Number = 0;
    private var mCy       as Lang.Number = 0;
    private var mRingR    as Lang.Number = 0;
    private var mBand     as Lang.Number = 0;
    private var mDiscR    as Lang.Number = 0;

    //! Class Constructor
    //!
    //! @param item The light menu item, which holds the state and sends the changes.
    //
    function initialize(item as HomeAssistantLightMenuItem) {
        View.initialize();
        mItem = item;
        buildControls();
    }

    //! Calculate the geometry for this screen, which may be round or rectangular.
    //!
    //! @param dc Device context
    //
    function onLayout(dc as Graphics.Dc) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var r  = (w < h ? w : h) / 2;
        mCx    = w / 2;
        mCy    = h / 2;
        mBand  = (r * 0.18).toNumber();
        if (mBand < 6) {
            mBand = 6;
        }
        // Leave a margin so the markers, wider than the band, are not clipped.
        mRingR = r - (r * 0.08).toNumber() - mBand / 2;
        mDiscR = (r * 0.40).toNumber();
    }

    //! Start the timer used to batch changes. Only one exists while this page is shown.
    //
    function onShow() as Void {
        mTimer = new Timer.Timer();
    }

    //! Leaving the page: send anything pending and release the timer.
    //
    function onHide() as Void {
        if (mTimer != null) {
            mTimer.stop();
            mTimer = null;
        }
        mItem.flush();
    }

    //! Draw the controller.
    //!
    //! @param dc Device context
    //
    function onUpdate(dc as Graphics.Dc) as Void {
        buildControls();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }

        var on     = mItem.isOn();
        var colour = lightColour();

        // Arcs
        var n = mControls.size();
        for (var c = 0; c < n; c++) {
            var ctrl  = mControls[c];
            var steps = stepsOf(ctrl);
            var seg   = spanOf(n) / steps;
            var start = startOf(c, n);
            dc.setPenWidth(mBand);
            for (var i = 0; i < steps; i++) {
                var a0 = start + i * seg;
                dc.setColor(segmentColour(ctrl, i, steps, colour), Graphics.COLOR_TRANSPARENT);
                dc.drawArc(
                    mCx,
                    mCy,
                    mRingR,
                    Graphics.ARC_CLOCKWISE,
                    toDcDegrees(a0 - 0.5),
                    toDcDegrees(a0 + seg + 0.5)
                );
            }
            dc.setPenWidth(1);

            // Marker. The colour and white arcs are alternatives, so only the one the light
            // is using has a marker, unless the other has the focus for the buttons.
            if (isInUse(ctrl) || c == mFocus) {
                var idx   = indexOf(ctrl, steps);
                var theta = Math.toRadians(start + (idx + 0.5) * seg);
                var px    = mCx + (mRingR * Math.sin(theta)).toNumber();
                var py    = mCy - (mRingR * Math.cos(theta)).toNumber();
                var big   = (c == mFocus) ? 0.75 : 0.6;
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(px, py, (mBand * big).toNumber());
                dc.setColor(segmentColour(ctrl, idx, steps, colour), Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(px, py, (mBand * (big - 0.18)).toNumber());
            }
        }

        // Power button
        if (mFocus == scFocusPower) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(mCx, mCy, mDiscR + 4);
        }
        dc.setColor(on ? colour : 0x303030, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(mCx, mCy, mDiscR);
        var ink = (on && isLight(colour)) ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        if (!on) {
            ink = 0xA0A0A0;
        }
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        drawPowerGlyph(dc, mCy - mDiscR / 3, mDiscR / 4);
        if (on && mItem.hasBrightness()) {
            dc.drawText(
                mCx,
                mCy + mDiscR / 4,
                Graphics.FONT_SMALL,
                mItem.getBrightness().format("%d") + "%",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
        }
    }

    // -- Input, called by HomeAssistantLightDelegate --------------------------------

    //! Move the focus to the next control, for button devices.
    //
    function nextFocus() as Void {
        mFocus++;
        if (mFocus >= mControls.size()) {
            mFocus = scFocusPower;
        }
        WatchUi.requestUpdate();
    }

    //! Adjust the focused control by one step.
    //!
    //! @param delta +1 to increase (clockwise), -1 to decrease.
    //
    function adjust(delta as Lang.Number) as Void {
        if (mFocus == scFocusPower) {
            setPower(delta > 0);
            return;
        }
        var ctrl  = mControls[mFocus];
        var steps = stepsOf(ctrl);
        var idx   = indexOf(ctrl, steps);
        // Stepping a colour arc the light is not using first switches to it, at its marker.
        if (isInUse(ctrl)) {
            idx += delta;
        }
        if (idx < 0) {
            idx = 0;
        } else if (idx >= steps) {
            idx = steps - 1;
        }
        setValue(ctrl, idx, steps);
    }

    //! Toggle the power.
    //
    function togglePower() as Void {
        setPower(!mItem.isOn());
    }

    //! The light this view controls.
    //
    function getItem() as HomeAssistantLightMenuItem {
        return mItem;
    }

    //! Interpret a screen tap.
    //!
    //! @return scHitPower, scHitNone, or `control slot * 100 + step index`.
    //
    function hitTest(x as Lang.Number, y as Lang.Number) as Lang.Number {
        var dx = x - mCx;
        var dy = y - mCy;
        var d2 = dx * dx + dy * dy;
        if (d2 <= mDiscR * mDiscR) {
            return scHitPower;
        }
        var inner = mRingR - mBand;
        if (d2 < inner * inner) {
            return scHitNone;
        }
        var n = mControls.size();
        for (var c = 0; c < n; c++) {
            var t = relAngle(c, x, y);
            if (t < spanOf(n)) {
                var steps = stepsOf(mControls[c]);
                var i     = (t / (spanOf(n) / steps)).toNumber();
                return c * 100 + (i < steps ? i : steps - 1);
            }
        }
        return scHitNone;
    }

    //! Apply a tap on an arc, as returned by `hitTest()`.
    //!
    //! @param x X coordinate.
    //! @param y Y coordinate.
    //
    function tapArc(hit as Lang.Number) as Void {
        var c = hit / 100;
        if (c < mControls.size()) {
            mFocus = c;
            setValue(mControls[c], hit % 100, stepsOf(mControls[c]));
        }
    }

    //! Start dragging, if the finger went down on an arc.
    //!
    //! @param x X coordinate.
    //! @param y Y coordinate.
    //!
    //! @return `true` if a drag of an arc has started.
    //
    function dragStart(x as Lang.Number, y as Lang.Number) as Lang.Boolean {
        var hit = hitTest(x, y);
        if (hit >= 0) {
            mDragCtrl = hit / 100;
            tapArc(hit);
            return true;
        }
        mDragCtrl = -1;
        return false;
    }

    //! Follow the finger around the arc being dragged. Once an arc is grabbed, the
    //! finger's angle alone decides the value: leaving the arc's span holds the value
    //! at the nearest end rather than jumping to a neighbouring arc.
    //!
    //! @param x X coordinate.
    //! @param y Y coordinate.
    //! @param end `true` when the finger has been lifted.
    //! @return `true` if an arc is being dragged.
    //
    function dragMove(x as Lang.Number, y as Lang.Number, end as Lang.Boolean) as Lang.Boolean {
        var c = mDragCtrl;
        if (c < 0 || c >= mControls.size()) {
            mDragCtrl = -1;
            return false;
        }
        var n     = mControls.size();
        var span  = spanOf(n);
        var steps = stepsOf(mControls[c]);
        var t     = relAngle(c, x, y);
        var i;
        if (t < span) {
            i = (t / (span / steps)).toNumber();
            if (i >= steps) {
                i = steps - 1;
            }
        } else {
            // In the gap beyond the arc: whichever end is nearer.
            i = (t - span < (360 - span) / 2) ? steps - 1 : 0;
        }
        setValue(mControls[c], i, steps);
        if (end) {
            // Sent after the usual debounce delay, so that a drag that turns out to be
            // the "back" gesture can still be undone, see HomeAssistantLightDelegate.leave().
            mDragCtrl = -1;
        }
        return true;
    }

    //! The timer has expired: send the batched changes.
    //
    function onTimer() as Void {
        mItem.flush();
    }

    // -- Implementation -------------------------------------------------------------

    //! Turn the light on or off.class
    //!
    //! @param on `true` to turn on, `false` to turn off.
    //
    private function setPower(on as Lang.Boolean) as Void {
        if (on != mItem.isOn()) {
            mItem.setPower(on);
            changed();
        }
    }

    //! Receive select position on a colour arc, and set the attribute to that value.
    //!
    //! @param ctrl  The control to set.
    //! @param idx   The step index or position on the arc.
    //! @param steps The number of steps for this control.
    //
    private function setValue(ctrl as Lang.Number, idx as Lang.Number, steps as Lang.Number) as Void {
        // Nothing to do if the value is unchanged and, for the colour arcs, already in use.
        if (isInUse(ctrl) && mItem.isOn() && idx == indexOf(ctrl, steps)) {
            WatchUi.requestUpdate(); // The focus may have moved
            return;
        }
        if (ctrl == scCtrlMixed) {
            // Hues first, then whites.
            if (idx < scHueSteps) {
                ctrl = scCtrlColour;
                steps = scHueSteps;
            } else {
                ctrl = scCtrlTemp;
                idx -= scHueSteps;
                steps = mixedWhites();
            }
        }
        var v = valueOf(ctrl, idx, steps);
        if (ctrl == scCtrlBright) {
            mItem.setBrightness(v);
        } else if (ctrl == scCtrlColour) {
            mItem.setHue(v);
        } else if (ctrl == scCtrlSat) {
            mItem.setSaturation(v);
        } else {
            mItem.setKelvin(v);
        }
        changed();
    }

    //! Redraw now, send shortly.
    //
    private function changed() as Void {
        if (mTimer != null) {
            mTimer.stop();
            mTimer.start(method(:onTimer), scDebounceMs, false);
        }
        WatchUi.requestUpdate();
    }

    //! Is the light using this control? Brightness always, the colour arcs (hue and
    //! saturation) and the white arc are alternatives depending on the light's mode.
    //!
    //! @param ctrl The control to check.
    //
    private function isInUse(ctrl as Lang.Number) as Lang.Boolean {
        return (ctrl == scCtrlBright) || (ctrl == scCtrlMixed) ||
               ((ctrl == scCtrlTemp) == mItem.isTempMode());
    }

    //! Decide which arcs to show: those the menu item asks for that the light supports.
    //
    private function buildControls() as Void {
        var c    = [] as Lang.Array<Lang.Number>;
        var want = mItem.getControls();
        if (mItem.hasBrightness() && (want & (1 << scCtrlBright)) != 0) {
            c.add(scCtrlBright);
        }
        // A light with both colour and white gets one arc for both, if both are wanted.
        var mixed = mItem.hasColour() && mItem.hasTemp() &&
                    (want & (1 << scCtrlColour)) != 0 && (want & (1 << scCtrlTemp)) != 0;
        if (mixed) {
            c.add(scCtrlMixed);
        } else if (mItem.hasColour() && (want & (1 << scCtrlColour)) != 0) {
            c.add(scCtrlColour);
        }
        if (mItem.hasColour() && (want & (1 << scCtrlSat)) != 0) {
            c.add(scCtrlSat);
        }
        if (!mixed && mItem.hasTemp() && (want & (1 << scCtrlTemp)) != 0) {
            c.add(scCtrlTemp);
        }
        mControls = c;
        if (mFocus >= c.size()) {
            mFocus = (c.size() > 0) ? 0 : scFocusPower;
        }
    }

    //! Angular size of each arc in degrees.
    //!
    //! @param n The number of arcs to display.
    //
    private function spanOf(n as Lang.Number) as Lang.Float {
        return (360.0 - n * scGapDeg) / n;
    }

    //! The angle of a point, clockwise from the start of arc `c`, in 0 to 360 degrees.
    //!
    //! @param c The arc index.
    //! @param x The X coordinate of the point.
    //! @param y The Y coordinate of the point.
    //!
    //! @return The angle of the point in degrees.
    //
    private function relAngle(c as Lang.Number, x as Lang.Number, y as Lang.Number) as Lang.Float {
        var t = Math.toDegrees(Math.atan2(x - mCx, mCy - y)) - startOf(c, mControls.size());
        while (t < 0) {
            t += 360;
        }
        while (t >= 360) {
            t -= 360;
        }
        return t.toFloat();
    }

    //! Start of arc `c` of `n`, clockwise from 12 o'clock. Arc 0 is centred at the top.
    //!
    //! @param c The arc index.
    //! @param n The number of arcs.
    //
    private function startOf(c as Lang.Number, n as Lang.Number) as Lang.Float {
        return (c * 360.0) / n - spanOf(n) / 2;
    }

    //! The number of steps for a control: brightness, colour, saturation or Kelvin.
    //!
    //! @param ctrl The control to check.
    //!
    //! @return The number of steps for this control.
    //
    private function stepsOf(ctrl as Lang.Number) as Lang.Number {
        if (ctrl == scCtrlBright) {
            return scBrightSteps;
        } else if (ctrl == scCtrlColour) {
            return scHueSteps;
        } else if (ctrl == scCtrlSat) {
            return scSatSteps;
        } else if (ctrl == scCtrlMixed) {
            return scHueSteps + mixedWhites();
        }
        var s = (mItem.getMaxKelvin() - mItem.getMinKelvin()) / scKelvinStep + 1;
        return s < 2 ? 2 : (s > scMaxTemps ? scMaxTemps : s);
    }

    //! The number of whites at the end of the mixed arc.
    //
    private function mixedWhites() as Lang.Number {
        var s = stepsOf(scCtrlTemp);
        return s > scMixedWhites ? scMixedWhites : s;
    }

    //! The value of step `i` of a control: percent, degrees or Kelvin.
    //!
    //! @param ctrl The control to check.
    //! @param i The step index.
    //! @param steps The number of steps.
    //!
    //! @return The value of the step.
    //
    private function valueOf(ctrl as Lang.Number, i as Lang.Number, steps as Lang.Number) as Lang.Number {
        if (ctrl == scCtrlBright) {
            return ((i + 1) * 100) / steps;
        } else if (ctrl == scCtrlColour) {
            return (i * 360) / steps;
        } else if (ctrl == scCtrlSat) {
            return (i * 100) / (steps - 1);
        }
        var min = mItem.getMinKelvin();
        return min + ((mItem.getMaxKelvin() - min) * i) / (steps - 1);
    }

    //! The step nearest to the light's current value for a control.
    //!
    //! @param ctrl The control to check.
    //! @param steps The number of steps.
    //!
    //! @return The index of the step nearest to the light's current value.
    //
    private function indexOf(ctrl as Lang.Number, steps as Lang.Number) as Lang.Number {
        var i;
        if (ctrl == scCtrlBright) {
            i = (mItem.getBrightness() * steps * 2 + 100) / 200 - 1;
        } else if (ctrl == scCtrlColour) {
            i = ((mItem.getHue() % 360) * steps * 2 + 360) / 720 % steps;
        } else if (ctrl == scCtrlSat) {
            i = (mItem.getSaturation() * (steps - 1) * 2 + 100) / 200;
        } else if (ctrl == scCtrlMixed) {
            return mItem.isTempMode() ? scHueSteps + indexOf(scCtrlTemp, mixedWhites())
                                      : indexOf(scCtrlColour, scHueSteps);
        } else {
            var min   = mItem.getMinKelvin();
            var range = mItem.getMaxKelvin() - min;
            i = ((mItem.getKelvin() - min) * (steps - 1) * 2 + range) / (range * 2);
        }
        return i < 0 ? 0 : (i >= steps ? steps - 1 : i);
    }

    //! The colour of the light as it is now, at full brightness.
    //!
    //! @return The RGB colour of the light.
    //
    private function lightColour() as Lang.Number {
        if (mItem.hasColour() && !mItem.isTempMode()) {
            return saturate(hueToRgb(mItem.getHue()), mItem.getSaturation());
        } else if (mItem.hasTemp()) {
            return kelvinToRgb(mItem.getKelvin());
        }
        return 0xFFD9A0; // Plain warm white
    }

    //! Calculate the arc segment's colour.
    //!
    //! @param ctrl The control to check.
    //! @param i The step index.
    //! @param steps The number of steps.
    //! @param colour The base colour.
    //!
    //! @return The RGB colour of the segment.
    //! 
    private function segmentColour(ctrl as Lang.Number, i as Lang.Number, steps as Lang.Number, colour as Lang.Number) as Lang.Number {
        if (ctrl == scCtrlBright) {
            // The light's own colour, from dim to full. Never fully black so the arc stays visible.
            return scale(colour, 40 + (215 * (i + 1)) / steps);
        } else if (ctrl == scCtrlColour) {
            return hueToRgb(valueOf(ctrl, i, steps));
        } else if (ctrl == scCtrlSat) {
            // From white to the light's hue at full saturation.
            return saturate(hueToRgb(mItem.getHue()), valueOf(ctrl, i, steps));
        } else if (ctrl == scCtrlMixed) {
            return (i < scHueSteps) ? hueToRgb(valueOf(scCtrlColour, i, scHueSteps))
                                    : kelvinToRgb(valueOf(scCtrlTemp, i - scHueSteps, mixedWhites()));
        }
        return kelvinToRgb(valueOf(ctrl, i, steps));
    }

    //! A power symbol: an open circle with a bar through the gap at the top.
    //!
    //! @param dc Device context
    //! @param cy The vertical centre of the symbol.
    //! @param r The radius of the symbol.
    //
    private function drawPowerGlyph(dc as Graphics.Dc, cy as Lang.Number, r as Lang.Number) as Void {
        dc.setPenWidth(r / 3 > 2 ? r / 3 : 2);
        dc.drawArc(mCx, cy, r, Graphics.ARC_CLOCKWISE, 60, 120);
        dc.drawLine(mCx, cy - r - r / 3, mCx, cy);
        dc.setPenWidth(1);
    }

    //! Convert a hue at full saturation and value to RGB.
    //!
    //! @param h The hue in degrees, 0 to 360.
    //!
    //! @return The RGB colour.
    //
    private function hueToRgb(h as Lang.Number) as Lang.Number {
        h = ((h % 360) + 360) % 360;
        var m = h % 120 - 60;
        var x = (255 * (60 - (m < 0 ? -m : m))) / 60;
        var sector = h / 60;
        if (sector == 0) {
            return 0xFF0000 | (x << 8);
        } else if (sector == 1) {
            return (x << 16) | 0x00FF00;
        } else if (sector == 2) {
            return 0x00FF00 | x;
        } else if (sector == 3) {
            return (x << 8) | 0x0000FF;
        } else if (sector == 4) {
            return (x << 16) | 0x0000FF;
        }
        return 0xFF0000 | x;
    }

    //! Approximate the colour of a black body at a colour temperature.
    //!
    //! @param k The colour temperature in Kelvin.
    //!
    //! @return The RGB colour.
    //
    private function kelvinToRgb(k as Lang.Number) as Lang.Number {
        var ks = [2000,     2700,     4000,     5500,     6500,     10000   ];
        var cs = [0xFF8912, 0xFFA757, 0xFFD1A3, 0xFFECE0, 0xFFF9FD, 0xC9D9FF];
        if (k <= ks[0]) {
            return cs[0];
        }
        for (var i = 1; i < ks.size(); i++) {
            if (k <= ks[i]) {
                var f  = k - ks[i - 1];
                var n  = ks[i] - ks[i - 1];
                var c0 = cs[i - 1];
                var c1 = cs[i];
                var r  = lerp((c0 >> 16) & 0xFF, (c1 >> 16) & 0xFF, f, n);
                var g  = lerp((c0 >>  8) & 0xFF, (c1 >>  8) & 0xFF, f, n);
                var b  = lerp( c0        & 0xFF,  c1        & 0xFF, f, n);
                return (r << 16) | (g << 8) | b;
            }
        }
        return cs[cs.size() - 1];
    }

    //! Linear interpolation between two values.
    //!
    //! @param a The start value.
    //! @param b The end value.
    //! @param f The fraction of the way from `a` to `b`.
    //! @param n The number of steps.
    //!
    //! @return The interpolated value.
    //
    private function lerp(a as Lang.Number, b as Lang.Number, f as Lang.Number, n as Lang.Number) as Lang.Number {
        return a + ((b - a) * f) / n;
    }

    //! Blend a colour towards white: `s` is the saturation in percent, 0 gives white.
    //!
    //! @param c The RGB colour.
    //! @param s The saturation in percent.
    //!
    //! @return The RGB colour.
    //
    private function saturate(c as Lang.Number, s as Lang.Number) as Lang.Number {
        var r = (c >> 16) & 0xFF;
        var g = (c >>  8) & 0xFF;
        var b =  c        & 0xFF;
        return ((255 - ((255 - r) * s) / 100) << 16) |
               ((255 - ((255 - g) * s) / 100) <<  8) |
                (255 - ((255 - b) * s) / 100);
    }

    //! Scale a colour's channels by `s`/255.
    //!
    //! @param c The RGB colour.
    //! @param s The scale factor.
    //!
    //! @return The scaled colour.
    //
    private function scale(c as Lang.Number, s as Lang.Number) as Lang.Number {
        return ((((c >> 16) & 0xFF) * s / 255) << 16) |
               ((((c >>  8) & 0xFF) * s / 255) <<  8) |
                (( c        & 0xFF) * s / 255);
    }

    //! Is the colour light enough to need dark text on top of it?
    //!
    //! @param c The RGB colour.
    //!
    //! @return `true` if the colour is light, `false` otherwise.
    //
    private function isLight(c as Lang.Number) as Lang.Boolean {
        var y = 5 * ((c >> 16) & 0xFF) + 9 * ((c >> 8) & 0xFF) + 2 * (c & 0xFF);
        return y > 16 * 140;
    }

    //! Convert a clockwise-from-12-o'clock angle to the `Dc` convention of
    //! anticlockwise from 3 o'clock, normalised to 0-359.
    //!
    //! @param a The angle in degrees.
    //!
    //! @return The angle in `Dc` convention.
    //
    private function toDcDegrees(a as Lang.Float) as Lang.Number {
        var d = (90 - a).toNumber() % 360;
        return d < 0 ? d + 360 : d;
    }
}

//! Input handling for the light controller.
//!
//! * Buttons: Start moves the focus (power, then each arc in turn), Up/Down adjust
//!   the focused control (on power: Up is on, Down is off), Back leaves.
//! * Touch: tap or drag along an arc to set it, tap the centre to toggle power, swipe
//!   up/down to adjust the last control touched, swipe right to leave. Dragging needs
//!   API 3.3, older devices simply never receive `onDrag()`.
//!
//! A plain `InputDelegate` is used rather than a `BehaviorDelegate`, because touch
//! devices turn a screen tap into an `onSelect()` behaviour.
//
(:lightView)
class HomeAssistantLightDelegate extends WatchUi.InputDelegate {
    private var mView    as HomeAssistantLightView;
    private var mTimer   as QuitTimer;
    // An arc was dragged, so ignore the up/down swipe that may be reported as the drag ends.
    private var mDragged as Lang.Boolean = false;
    // When the last tap or drag event was handled, see leave().
    private var mTapAt   as Lang.Number = -HomeAssistantLightView.scUndoMs;

    function initialize(view as HomeAssistantLightView) {
        InputDelegate.initialize();
        mView  = view;
        mTimer = getApp().getQuitTimer();
    }

    function onKey(evt as WatchUi.KeyEvent) as Lang.Boolean {
        mTimer.reset();
        mDragged = false;
        var key = evt.getKey();
        if (key == WatchUi.KEY_UP) {
            mView.adjust(1);
        } else if (key == WatchUi.KEY_DOWN) {
            mView.adjust(-1);
        } else if (key == WatchUi.KEY_ENTER) {
            mView.nextFocus();
        } else if (key == WatchUi.KEY_ESC) {
            leave();
        } else {
            return false;
        }
        return true;
    }

    function onTap(evt as WatchUi.ClickEvent) as Lang.Boolean {
        mTimer.reset();
        mDragged = false;
        var xy  = evt.getCoordinates();
        var hit = mView.hitTest(xy[0], xy[1]);
        mView.getItem().saveUndo();
        mTapAt = System.getTimer();
        if (hit == HomeAssistantLightView.scHitPower) {
            mView.togglePower();
        } else if (hit >= 0) {
            mView.tapArc(hit);
        }
        return true;
    }

    //! Drag along an arc to set it.
    //
    function onDrag(evt as WatchUi.DragEvent) as Lang.Boolean {
        mTimer.reset();
        var xy   = evt.getCoordinates();
        var type = evt.getType();
        // A drag may be the start of the "back" gesture, so it can be undone like a tap.
        mTapAt = System.getTimer();
        if (type == WatchUi.DRAG_TYPE_START) {
            mView.getItem().saveUndo();
            mDragged = mView.dragStart(xy[0], xy[1]);
            return mDragged;
        }
        return mView.dragMove(xy[0], xy[1], type == WatchUi.DRAG_TYPE_STOP);
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Lang.Boolean {
        mTimer.reset();
        var dir     = evt.getDirection();
        var dragged = mDragged;
        mDragged    = false;
        if (dir == WatchUi.SWIPE_UP) {
            if (!dragged) {
                mView.adjust(1);
            }
        } else if (dir == WatchUi.SWIPE_DOWN) {
            if (!dragged) {
                mView.adjust(-1);
            }
        } else if (dir == WatchUi.SWIPE_RIGHT) {
            leave();
        } else {
            return false;
        }
        return true;
    }

    //! Return to the menu. Some devices report a tap or a drag as well as the "back"
    //! gesture (swipe right from the edge of the screen), and the edge is where the
    //! arcs are. So a tap or drag just before leaving is taken to be part of that
    //! gesture and undone rather than sent.
    //
    private function leave() as Void {
        if (System.getTimer() - mTapAt < HomeAssistantLightView.scUndoMs) {
            mView.getItem().undo();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
