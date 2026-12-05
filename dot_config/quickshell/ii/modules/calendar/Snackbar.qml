import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The Undo bar after a delete, a tick or a day given (06 specs "Snackbar", M17, F15). `undoButton` is
// there for a host that moves focus to Undo when a delete leaves nothing to focus. The time is checked
// on each tick of Backend.now, not in a binding: hiding the bar takes Undo's focus, which would feed
// back into it.
Rectangle {
    id: root

    property var offer: Calendar.undoOffer
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    readonly property int shownMs: 10000
    readonly property bool shown: offer !== null && !_gone
    readonly property alias undoButton: undoButton

    signal undone

    property double _since: 0
    property double _pausedMs: 0
    property double _pausedAt: -1
    property real _rise: 0
    property bool _gone: true
    readonly property int _backendTickMs: 1000
    readonly property bool _paused: undoButton.activeFocus || hover.hovered

    function _restart() {
        _since = Backend.now;
        _pausedMs = 0;
        _pausedAt = _paused ? Backend.now : -1;
        _gone = offer === null;
        _check();
    }

    function _check() {
        if (_gone)
            return;
        const elapsed = (_pausedAt >= 0 ? _pausedAt : Backend.now) - _since - _pausedMs;
        if (elapsed < shownMs && CalendarText.undoRemaining(offer, Backend.now) > _backendTickMs)
            return;
        _gone = true;
        if (offer === Calendar.undoOffer)
            Calendar.dismissUndo();
    }

    Connections {
        target: Backend
        function onNowChanged() {
            root._check();
        }
    }

    onOfferChanged: _restart()
    on_PausedChanged: {
        if (_paused) {
            _pausedAt = Backend.now;
        } else if (_pausedAt >= 0) {
            _pausedMs += Backend.now - _pausedAt;
            _pausedAt = -1;
        }
    }
    onShownChanged: {
        appear.stop();
        if (shown && !reducedMotion) {
            appear.start();
        } else {
            opacity = 1;
            _rise = 0;
        }
    }
    Component.onCompleted: _restart()

    visible: shown
    implicitWidth: 420
    implicitHeight: bar.implicitHeight + 16
    width: Math.min(implicitWidth, (parent?.width ?? implicitWidth + 32) - 32)
    radius: Appearance.rounding.small
    color: Appearance.colors.colTooltip
    transform: Translate {
        y: root._rise
    }
    Accessible.role: Accessible.StaticText
    Accessible.name: offer?.text ?? ""

    ParallelAnimation {
        id: appear
        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: 350
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "_rise"
            from: 8
            to: 0
            duration: 350
            easing.type: Easing.OutCubic
        }
    }

    HoverHandler {
        id: hover
    }

    RowLayout {
        id: bar
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 8
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 8

        StyledText {
            Layout.fillWidth: true
            text: root.offer?.text ?? ""
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnTooltip
            Accessible.ignored: true
        }
        RippleButton {
            id: undoButton
            Accessible.name: Translation.tr("Undo")
            onClicked: {
                Calendar.undo(null);
                root.undone();
            }
            contentItem: StyledText {
                text: Translation.tr("Undo")
                wrapMode: Text.NoWrap
                color: Appearance.colors.colPrimary
                font.underline: undoButton.visualFocus
            }
        }
    }
}
