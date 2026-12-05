import qs.modules.common.widgets
import QtQuick

// Masked text field (07 specs "Masked text field"): a MaterialTextField that shows dots as typed and
// after, for a secret such as a calendar's private link. Its accessible name is `label`, never its text.
// `pasting` fires before a paste lands in it.
MaterialTextField {
    id: root

    property string label: ""

    signal pasting

    echoMode: TextInput.Password
    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText
    Accessible.name: label
    Keys.onPressed: event => {
        if (event.matches(StandardKey.Paste))
            root.pasting();
    }
}
