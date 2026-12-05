import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Select (06 specs "Select"): a label over a RippleButton face that shows the chosen option; its choices
// open in a Popup of RippleButtons. `options` is [{text, value}]. Up and Down on the face choose the
// option before or after, a letter the next option it starts, Space or Enter opens the choices. The
// choices close as the Select is hidden, with its dialog or its window.
ColumnLayout {
    id: root

    property string label: ""
    property var options: []
    property var value: null
    readonly property int currentIndex: options.findIndex(option => option.value === value)
    readonly property string currentText: currentIndex < 0 ? "" : options[currentIndex].text
    readonly property alias face: face
    readonly property alias choices: choices

    signal activated(var value)

    onVisibleChanged: {
        if (!visible)
            root.choices.close();
    }

    function choose(index) {
        if (index < 0 || index >= options.length)
            return;
        value = options[index].value;
        activated(value);
    }

    function _typed(letter) {
        const count = options.length;
        for (let step = 1; step <= count; step++) {
            const index = (currentIndex + step) % count;
            if (options[index].text.toLowerCase().startsWith(letter)) {
                choose(index);
                return true;
            }
        }
        return false;
    }

    spacing: 4

    StyledText {
        text: root.label
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
        Accessible.ignored: true
    }

    RippleButton {
        id: face

        implicitWidth: 160
        implicitHeight: 36
        horizontalPadding: 12
        buttonRadius: Appearance.rounding.small
        colBackground: Appearance.colors.colLayer2
        Accessible.role: Accessible.ComboBox
        Accessible.name: root.label
        Accessible.description: root.currentText
        onClicked: choices.open()
        Keys.onUpPressed: root.choose(root.currentIndex - 1)
        Keys.onDownPressed: root.choose(root.currentIndex + 1)
        Keys.onReturnPressed: choices.open()
        Keys.onEnterPressed: choices.open()
        Keys.onPressed: event => {
            if (event.text.length === 1 && /\S/.test(event.text) && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
                event.accepted = root._typed(event.text.toLowerCase());
        }

        contentItem: RowLayout {
            spacing: 4

            StyledText {
                Layout.fillWidth: true
                text: root.currentText
                elide: Text.ElideRight
                color: Appearance.colors.colOnLayer2
                Accessible.ignored: true
            }
            MaterialSymbol {
                text: "expand_more"
                iconSize: 19
                color: Appearance.colors.colOnLayer2
                Accessible.ignored: true
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            visible: face.visualFocus
            radius: face.buttonRadius + 3
            color: "transparent"
            border.width: 2
            border.color: Appearance.colors.colPrimary
        }

        Popup {
            id: choices

            y: face.height + 4
            width: Math.max(face.width, list.implicitWidth + 8)
            padding: 4
            modal: true
            dim: false
            focus: true
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
            onOpened: optionRepeater.itemAt(Math.max(0, root.currentIndex))?.forceActiveFocus()
            onClosed: face.forceActiveFocus()

            background: Rectangle {
                radius: Appearance.rounding.small
                color: Appearance.m3colors.m3surfaceContainerHigh
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant
            }

            contentItem: ColumnLayout {
                id: list

                spacing: 0

                Repeater {
                    id: optionRepeater

                    model: root.options

                    delegate: RippleButton {
                        id: option

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: 36
                        horizontalPadding: 12
                        buttonText: modelData.text
                        toggled: index === root.currentIndex
                        Accessible.role: Accessible.ListItem
                        Accessible.name: modelData.text
                        Accessible.selected: toggled
                        onClicked: {
                            root.choose(index);
                            choices.close();
                        }
                        Keys.onReturnPressed: option.click()
                        Keys.onEnterPressed: option.click()
                        Keys.onUpPressed: optionRepeater.itemAt(Math.max(0, index - 1)).forceActiveFocus()
                        Keys.onDownPressed: optionRepeater.itemAt(Math.min(root.options.length - 1, index + 1)).forceActiveFocus()

                        contentItem: StyledText {
                            text: option.buttonText
                            color: option.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                            Accessible.ignored: true
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: option.activeFocus
                            radius: option.buttonRadius
                            color: "transparent"
                            border.width: 2
                            border.color: Appearance.colors.colPrimary
                        }
                    }
                }
            }
        }
    }
}
