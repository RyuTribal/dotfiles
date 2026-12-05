import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// Add calendar (layout.md "add-calendar"): a name and the calendar's private link in a MaskedTextField.
// The link is sent with the clipboard entry it was pasted from, as Clipboard.currentId read at the
// paste, and is cleared whenever the dialog closes. `phase` is "", "checking", "error", "offline" or
// "full" (no room for another calendar).
Controls.Popup {
    id: root

    property Item opener: null
    property string phase: ""
    property string message: ""
    property string nameError: ""
    property string linkError: ""
    property string clipboardId: ""
    readonly property bool shown: visible
    readonly property alias nameField: nameInput
    readonly property alias linkField: linkInput
    property int _seq: 0

    signal added(string name)

    function open(opener) {
        root.opener = opener;
        _reset();
        visible = true;
    }

    function add() {
        if (phase === "checking")
            return;
        const name = nameInput.text.trim();
        nameError = name === "" ? Translation.tr("Enter a name.") : "";
        linkError = /^https:\/\//i.test(linkInput.text) ? "" : Translation.tr("The link must start with https://");
        if (nameError !== "" || linkError !== "") {
            (nameError !== "" ? nameInput : linkInput).forceActiveFocus();
            return;
        }
        const seq = ++_seq;
        phase = "checking";
        message = Translation.tr("Checking the link…");
        Calendar.subscribe(name, linkInput.text, clipboardId, outcome => {
            if (seq !== root._seq)
                return;
            if (outcome.ok) {
                root.close();
                root.added(name);
            } else if (outcome.reason === "offline") {
                root.phase = "offline";
                root.message = Translation.tr("You are offline. Connect, then add the calendar. Your name and link are still here.");
            } else if (outcome.reason === "too_many_feeds") {
                root.phase = "full";
                root.message = Translation.tr("No room for another calendar. Remove one first.");
            } else if (outcome.field === "name" && Calendar.feeds.some(feed => feed.label === name)) {
                root.phase = "";
                root.message = "";
                root.nameError = CalendarText.fill(Translation.tr("A calendar named \"%1\" already exists. Choose another name."), [name]);
                nameInput.forceActiveFocus();
            } else {
                root.phase = "error";
                root.message = CalendarText.fill(Translation.tr("Could not add it: %1. Your name and link are still here."), [outcome.text]);
            }
        });
    }

    function _reset() {
        _seq += 1;
        phase = "";
        message = "";
        nameError = "";
        linkError = "";
        clipboardId = "";
        nameInput.clear();
        linkInput.clear();
    }

    function _focus() {
        if (!dialog.visible)
            return;
        if (phase === "full")
            cancelButton.forceActiveFocus();
        else if (phase === "")
            nameInput.forceActiveFocus();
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
    onPhaseChanged: Qt.callLater(_focus)
    onClosed: {
        _reset();
        if (opener?.visible)
            opener.forceActiveFocus();
    }

    contentItem: WindowDialog {
        id: dialog

        show: root.visible
        backgroundHeight: Math.min(body.implicitHeight + 2 * Appearance.rounding.large, root.height - 20)
        onDismiss: root.close()
        onVisibleChanged: root._focus()
        Keys.onReturnPressed: root.phase === "full" ? root.close() : root.add()
        Keys.onEnterPressed: root.phase === "full" ? root.close() : root.add()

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
                    text: Translation.tr("Add calendar")
                    wrapMode: Text.Wrap
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.phase !== "full"
                    spacing: 4

                    StyledText {
                        text: Translation.tr("Name")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.ignored: true
                    }
                    MaterialTextField {
                        id: nameInput

                        Layout.fillWidth: true
                        Accessible.name: Translation.tr("Name")
                        Accessible.description: root.nameError
                        onTextEdited: root.nameError = ""
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: root.nameError !== ""
                        text: root.nameError
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colError
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.phase !== "full"
                    spacing: 4

                    StyledText {
                        text: Translation.tr("Link (hidden as you type)")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.ignored: true
                    }
                    MaskedTextField {
                        id: linkInput

                        Layout.fillWidth: true
                        label: Translation.tr("Link (hidden as you type)")
                        Accessible.description: root.linkError
                        onPasting: root.clipboardId = Clipboard.currentId
                        onTextEdited: {
                            root.linkError = "";
                            if (text === "")
                                root.clipboardId = "";
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: Translation.tr("Paste the calendar's private link. The link must start with https://")
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: root.linkError !== ""
                        text: root.linkError
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colError
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                }

                StatusLine {
                    Layout.fillWidth: true
                    kind: root.phase === "checking" ? "info" : root.phase === "error" ? "error" : "warn"
                    text: root.message
                }

                WindowDialogButtonRow {
                    Layout.fillWidth: true

                    Layout.margins: 0

                    Item {
                        Layout.fillWidth: true
                    }
                    CalendarButton {
                        id: cancelButton

                        variant: root.phase === "full" ? "primary" : "secondary"
                        buttonText: Translation.tr("Cancel")
                        onClicked: root.close()
                    }
                    CalendarButton {
                        visible: root.phase !== "full"
                        variant: "primary"
                        buttonText: Translation.tr("Add calendar")
                        busy: root.phase === "checking"
                        busyText: Translation.tr("Adding…")
                        onClicked: root.add()
                    }
                }
            }
        }
    }
}
