import "../../services/calendar.js" as CalendarText
import qs
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Time field (06 specs "Time field"): a label over two boxes, hh and mm, digits only. A box is bad when
// it is empty or above its range; it is marked once it holds two digits, or once it is left empty after
// an edit, and the message shows while a box is marked. `error` is the host's own message (the order
// error), shown while no box is marked.
ColumnLayout {
    id: root

    property string label: ""
    property string example: "" // "hh:mm", for the message
    property string error: ""
    readonly property alias hoursBox: hours
    readonly property alias minutesBox: minutes
    readonly property bool valid: _good(hours.text, 23) && _good(minutes.text, 59)
    readonly property int minuteOfDay: valid ? Number(hours.text) * 60 + Number(minutes.text) : -1
    readonly property bool marked: hours.marked || minutes.marked
    readonly property string message: !enabled ? "" : marked ? CalendarText.fill(Translation.tr("Enter the time as hh:mm, for example %1."), [example]) : error

    function set(hour, minute) {
        hours.text = CalendarText.pad2(hour);
        minutes.text = CalendarText.pad2(minute);
        clear();
    }

    function clear() {
        hours.marked = false;
        minutes.marked = false;
        hours.edited = false;
        minutes.edited = false;
        error = "";
    }

    // Marks every bad box, as Save does, and gives back the first one, or null when both are good.
    function check() {
        hours.marked = !_good(hours.text, 23);
        minutes.marked = !_good(minutes.text, 59);
        return hours.marked ? hours : minutes.marked ? minutes : null;
    }

    function _good(text, top) {
        return text !== "" && Number(text) <= top;
    }

    function _changed(box, top) {
        if (_good(box.text, top))
            box.marked = false;
        else if (box.text.length === 2)
            box.marked = true;
    }

    function _step(box, top, by) {
        const value = box.text === "" ? 0 : Number(box.text);
        box.text = CalendarText.pad2(value > top ? top : (value + by + top + 1) % (top + 1));
        box.edited = true;
    }

    spacing: 4
    onEnabledChanged: if (!enabled)
        clear()

    StyledText {
        text: root.label
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
        Accessible.ignored: true
    }

    RowLayout {
        spacing: 4

        MaterialTextField {
            id: hours

            property bool marked: false
            property bool edited: false

            implicitWidth: 48
            horizontalAlignment: TextInput.AlignHCenter
            placeholderText: "hh"
            inputMethodHints: Qt.ImhDigitsOnly
            validator: RegularExpressionValidator {
                regularExpression: /\d{0,2}/
            }
            Accessible.name: root.label + " hh"
            Accessible.description: marked ? root.message : ""
            onTextChanged: root._changed(hours, 23)
            onTextEdited: {
                edited = true;
                if (text.length === 2)
                    minutes.forceActiveFocus();
            }
            onActiveFocusChanged: if (!activeFocus && edited && text === "")
                marked = true
            Keys.onUpPressed: root._step(hours, 23, 1)
            Keys.onDownPressed: root._step(hours, 23, -1)
        }
        StyledText {
            text: ":"
            Accessible.ignored: true
        }
        MaterialTextField {
            id: minutes

            property bool marked: false
            property bool edited: false

            implicitWidth: 48
            horizontalAlignment: TextInput.AlignHCenter
            placeholderText: "mm"
            inputMethodHints: Qt.ImhDigitsOnly
            validator: RegularExpressionValidator {
                regularExpression: /\d{0,2}/
            }
            Accessible.name: root.label + " mm"
            Accessible.description: marked ? root.message : ""
            onTextChanged: root._changed(minutes, 59)
            onTextEdited: edited = true
            onActiveFocusChanged: if (!activeFocus && edited && text === "")
                marked = true
            Keys.onUpPressed: root._step(minutes, 59, 1)
            Keys.onDownPressed: root._step(minutes, 59, -1)
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.message !== ""
        text: root.message
        wrapMode: Text.Wrap
        color: Appearance.colors.colError
        font.pixelSize: Appearance.font.pixelSize.smaller
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
}
