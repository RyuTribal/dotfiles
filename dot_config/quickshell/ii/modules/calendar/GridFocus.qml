import QtQuick
import QtQuick.Controls

// `outlined` holds only under keyboard focus (F34): a Tab onto the grid or a key in it, never a pointer
// or the window's own focus on arrival.
Control {
    id: root

    property int columns: 7
    property int firstRow: 0
    property int lastRow: 0
    property int column: 0
    property int row: 0
    property bool keyed: false
    readonly property bool outlined: activeFocus && (keyed || focusReason === Qt.TabFocusReason || focusReason === Qt.BacktabFocusReason)

    signal moved(int column, int row)
    signal entered

    function pointed(column, row) {
        keyed = false;
        forceActiveFocus(Qt.MouseFocusReason);
        moved(column, row);
    }

    focusPolicy: Qt.TabFocus
    padding: 0
    Accessible.role: Accessible.Table
    Accessible.focusable: true
    onActiveFocusChanged: {
        if (!activeFocus)
            keyed = false;
    }

    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier))
            return;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            entered();
            event.accepted = true;
            return;
        }
        const target = {
            [Qt.Key_Left]: [column - 1, row],
            [Qt.Key_Right]: [column + 1, row],
            [Qt.Key_Up]: [column, row - 1],
            [Qt.Key_Down]: [column, row + 1],
            [Qt.Key_Home]: [0, row],
            [Qt.Key_End]: [columns - 1, row]
        }[event.key];
        if (target === undefined)
            return;
        event.accepted = true;
        keyed = true;
        if (target[0] < 0 || target[0] >= columns || target[1] < firstRow || target[1] > lastRow)
            return;
        moved(target[0], target[1]);
    }
}
