import QtQuick

// One line of text as cyber.css sets it, line-height 1: the box is as tall as the type and the glyphs sit
// in it as CSS centres them, half the leading off each side (which for these fonts is negative).
Text {
    topPadding: (font.pixelSize - contentHeight) / 2
    bottomPadding: topPadding
}
