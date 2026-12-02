import QtQuick
import QtQuick.Controls

// A plain Button with the RippleButton properties the views set, without its ripple, its Qt5Compat
// effects or the Appearance colours and animations it reads.
Button {
    property bool toggled
    property string buttonText
    property real buttonRadius
    property color colBackground
    property color colBackgroundHover
    property color colBackgroundToggled
    property color colBackgroundToggledHover
    property color colRipple
    property color colRippleToggled

    background: Item {}
}
