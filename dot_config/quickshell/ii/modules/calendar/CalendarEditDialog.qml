import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// Edit calendar (layout.md "calendar-edit"): rename a subscribed calendar, check it now, or remove it
// after the confirmation. `feed` is the topic's FeedRow; `phase` is "" or "confirm".
Controls.Popup {
    id: root

    property var feed: null
    property Item opener: null
    property string phase: ""
    property string nameError: ""
    property string message: ""
    property string messageKind: "info"
    property bool busy: false
    readonly property bool shown: visible
    readonly property string label: feed?.label ?? ""
    readonly property alias nameField: nameInput
    readonly property alias headingText: title
    readonly property string statusText: {
        const at = feed?.checked_at ?? feed?.fetched_at ?? null;
        return feed === null ? "" : at === null ? CalendarText.fill(Translation.tr("Status: %1"), [feed.status]) : CalendarText.fill(Translation.tr("Status: %1, as of %2"), [feed.status, CalendarText.timeText(at)]);
    }
    property int _seq: 0

    function open(feed, opener) {
        root.feed = feed;
        root.opener = opener;
        _seq += 1;
        phase = "";
        nameError = "";
        message = "";
        busy = false;
        nameInput.text = feed.label;
        visible = true;
    }

    function checkNow() {
        _call(done => Calendar.refresh(feed.id, done), Translation.tr("check it now"), () => {
            root.messageKind = "info";
            root.message = CalendarText.fill(Translation.tr("%1 checked just now."), [root.label]);
        });
    }

    function saveName() {
        const name = nameInput.text.trim();
        if (name === "") {
            nameError = Translation.tr("Enter a name.");
            nameInput.forceActiveFocus();
            return;
        }
        if (name === label) {
            close();
            return;
        }
        _call(done => Calendar.rename(feed.id, name, done), Translation.tr("save the name"), () => root.close(), outcome => {
            if (outcome.field !== "name" || !Calendar.feeds.some(other => other.label === name && other.id !== root.feed.id))
                return false;
            root.nameError = CalendarText.fill(Translation.tr("A calendar named \"%1\" already exists. Choose another name."), [name]);
            nameInput.forceActiveFocus();
            return true;
        });
    }

    function removeNow() {
        _call(done => Calendar.unsubscribe(feed.id, done), Translation.tr("remove it"), () => root.close(), () => {
            root.phase = "";
            return false;
        });
    }

    function _call(send, action, succeeded, refused) {
        if (busy)
            return;
        const seq = ++_seq;
        busy = true;
        message = "";
        send(outcome => {
            if (seq !== root._seq)
                return;
            root.busy = false;
            if (outcome.ok) {
                succeeded();
            } else if (!(refused?.(outcome) ?? false)) {
                root.messageKind = "error";
                root.message = CalendarText.fill(Translation.tr("Could not %1: %2."), [action, outcome.text]);
            }
        });
    }

    function _dismiss() {
        if (phase === "confirm")
            phase = "";
        else
            close();
    }

    function _focus() {
        if (!dialog.visible)
            return;
        if (phase === "confirm")
            keepButton.forceActiveFocus();
        else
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
        _seq += 1;
        busy = false;
        phase = "";
        if (opener?.visible)
            opener.forceActiveFocus();
    }

    contentItem: WindowDialog {
        id: dialog

        show: root.visible
        backgroundHeight: Math.min(body.implicitHeight + 2 * Appearance.rounding.large, root.height - 20)
        onDismiss: root._dismiss()
        onVisibleChanged: root._focus()
        Keys.onReturnPressed: root.phase === "confirm" ? root._dismiss() : root.saveName()
        Keys.onEnterPressed: root.phase === "confirm" ? root._dismiss() : root.saveName()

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
                    id: title

                    Layout.fillWidth: true
                    text: root.phase === "confirm" ? Translation.tr("Remove %1?").arg(root.label) : Translation.tr("Edit %1").arg(root.label)
                    wrapMode: Text.Wrap
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: root.phase === "confirm"
                    text: CalendarText.fill(Translation.tr("Remove \"%1\"? Its events disappear from here and its saved link is deleted. To bring it back, paste the link again."), [root.label])
                    wrapMode: Text.Wrap
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.phase === ""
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

                StatusLine {
                    Layout.fillWidth: true
                    visible: root.phase === ""
                    kind: root.message === "" ? "info" : root.messageKind
                    text: root.message !== "" ? root.message : root.statusText
                    actionText: root.message === "" || root.messageKind === "info" ? Translation.tr("Check now") : ""
                    onAction: root.checkNow()
                }

                CalendarButton {
                    variant: "danger"
                    symbol: "delete"
                    buttonText: Translation.tr("Remove calendar")
                    busy: root.busy && root.phase === "confirm"
                    busyText: Translation.tr("Remove calendar")
                    onClicked: root.phase === "confirm" ? root.removeNow() : root.phase = "confirm"
                }

                WindowDialogButtonRow {
                    Layout.fillWidth: true

                    Layout.margins: 0

                    Item {
                        Layout.fillWidth: true
                    }
                    CalendarButton {
                        visible: root.phase === ""
                        buttonText: Translation.tr("Close")
                        onClicked: root.close()
                    }
                    CalendarButton {
                        visible: root.phase === ""
                        variant: "primary"
                        buttonText: Translation.tr("Save name")
                        busy: root.busy
                        busyText: Translation.tr("Save name")
                        onClicked: root.saveName()
                    }
                    CalendarButton {
                        id: keepButton

                        visible: root.phase === "confirm"
                        variant: "primary"
                        buttonText: Translation.tr("Keep calendar")
                        onClicked: root.phase = ""
                    }
                }
            }
        }
    }
}
