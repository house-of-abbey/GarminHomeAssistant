//-----------------------------------------------------------------------------------
//
// Distributed under MIT Licence
//   See https://github.com/house-of-abbey/GarminHomeAssistant/blob/main/LICENSE
//
//-----------------------------------------------------------------------------------
//
// GarminHomeAssistant is a Garmin IQ application written in Monkey C and routinely
// tested on a Venu 2 device. The source code is provided at:
//            https://github.com/house-of-abbey/GarminHomeAssistant
//
// fastiuk, 28 December 2026
//
//-----------------------------------------------------------------------------------

using Toybox.Application.Storage;
using Toybox.Lang;
using Toybox.System;

//! The rendered templates of a customised glance. It takes a moment to fetch them, so a glance starts with those of the
//! previous glance, or newer ones from the background service.
//!
//! NB. This is not a part of `HomeAssistantApp`, because the background service loads that class too.
//
(:glance)
class HomeAssistantGlanceTexts {
    //! How long to display the stored texts while waiting for new ones, as the user cannot tell that they are old.
    private static const scStoredTextsMs as Lang.Number = 10000; // ms

    private var mTexts   as Lang.Dictionary?;
    private var mIsNew   as Lang.Boolean = false;
    private var mStarted as Lang.Number  = System.getTimer();

    //! Class Constructor
    //
    function initialize() {
        mTexts = Storage.getValue(HomeAssistantApp.scStorageKeyTexts) as Lang.Dictionary?;
    }

    //! Return the texts to display.
    //!
    //! @return A dictionary with the names of the templates as keys (or null)
    //
    function get() as Lang.Dictionary? {
        return (mIsNew || System.getTimer() - mStarted < scStoredTextsMs) ? mTexts : null;
    }

    //! Set new texts, and store them for the next glance. This is called every few seconds, so only store them if they
    //! have changed.
    //!
    //! @param texts A dictionary with the names of the templates as keys.
    //
    function set(texts as Lang.Dictionary) as Void {
        if (mTexts == null || !mTexts.toString().equals(texts.toString())) {
            Storage.setValue(HomeAssistantApp.scStorageKeyTexts, texts);
        }
        mTexts = texts;
        mIsNew = true;
    }
}
