import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// Select date (layout.md "date-picker"): the picked day large, a Mini month and a typed date. Set date
// gives `picked` only for a day that exists (calendar.js checkDateText); any other text keeps the dialog
// open with the error under the box and focus in it, so nothing rolls over or is clamped (F41).
Controls.Popup {
    id: root

    property string day: ""
    property Item opener: null
    property string error: ""
    readonly property bool shown: visible
    readonly property alias typed: typedInput
    readonly property alias month: monthGrid

    signal picked(string day)

    function open(day, opener) {
        root.day = day;
        root.opener = opener;
        error = "";
        typedInput.text = _typedOf(day);
        monthGrid.day = day;
        monthGrid.shownMonth = day;
        monthGrid.activeDay = day;
        visible = true;
    }

    function setDate() {
        const checked = CalendarText.checkDateText(typedInput.text);
        if (!checked.ok) {
            error = CalendarText.fill(Translation.tr("Enter the date as %1, for example %2."), ["dd/mm/yyyy", _typedOf(Calendar.day !== "" ? Calendar.day : day)]);
            typedInput.forceActiveFocus();
            return;
        }
        close();
        picked(checked.date);
    }

    function _typedOf(day) {
        return day.slice(8) + "/" + day.slice(5, 7) + "/" + day.slice(0, 4);
    }

    x: 0
    y: 0
    width: parent?.width ?? 0
    height: parent?.height ?? 0
    modal: true
    dim: false
    padding: 0
    focus: true
    closePolicy: Controls.Popup.NoAutoClose
    background: null
    onClosed: {
        if (opener?.visible)
            opener.forceActiveFocus();
    }

    contentItem: WindowDialog {
        show: root.visible
        backgroundHeight: Math.min(body.implicitHeight + 2 * Appearance.rounding.large, root.height - 20)
        onDismiss: root.close()
        onVisibleChanged: if (visible)
            monthGrid.grid.forceActiveFocus()
        Keys.onReturnPressed: root.setDate()
        Keys.onEnterPressed: root.setDate()

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: body

                width: parent.width
                spacing: 12

                WindowDialogTitle {
                    Layout.fillWidth: true
                    text: Translation.tr("Select date")
                    wrapMode: Text.Wrap
                }
                StyledText {
                    text: root.day === "" ? "" : CalendarText.dateText(root.day, Translation.tr)
                    font.pixelSize: Appearance.font.pixelSize.huge
                }
                MiniMonth {
                    id: monthGrid

                    Layout.alignment: Qt.AlignHCenter
                    onPicked: picked => {
                        root.day = picked;
                        monthGrid.day = picked;
                        typedInput.text = root._typedOf(picked);
                        root.error = "";
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    StyledText {
                        text: Translation.tr("Type a date, %1").arg("dd/mm/yyyy")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.ignored: true
                    }
                    MaterialTextField {
                        id: typedInput

                        Layout.fillWidth: true
                        Accessible.name: Translation.tr("Type a date, %1").arg("dd/mm/yyyy")
                        Accessible.description: root.error
                        onTextEdited: root.error = ""
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: root.error !== ""
                        text: root.error
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colError
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                }
                WindowDialogButtonRow {
                    Layout.fillWidth: true
                    Layout.margins: 0

                    Item {
                        Layout.fillWidth: true
                    }
                    CalendarButton {
                        buttonText: Translation.tr("Cancel")
                        onClicked: root.close()
                    }
                    CalendarButton {
                        variant: "primary"
                        buttonText: Translation.tr("Set date")
                        onClicked: root.setDate()
                    }
                }
            }
        }
    }
}
