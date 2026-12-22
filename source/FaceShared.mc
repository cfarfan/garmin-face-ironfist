import Toybox.Lang;

//! Fonts and pictures that don't depend on the colour theme, loaded once by the first copy of the
//! face and reused by every other one (the Customize menu's live preview makes a second
//! GaugeFieldView; on the watch it can be alive together with the face, and two full sets of
//! fonts and pictures didn't fit in the watch face's 128 KB).
module FaceShared {
    //! See GaugeFieldView.onLayout for what is in it; null until the first layout.
    var parts as Array? = null;
    //! [week start (0 Sunday, 1 Monday), the 7 day-letter pictures, their top-left corners]
    var week as Array? = null;
}
