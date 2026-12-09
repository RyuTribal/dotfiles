pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.surfaces.lock as Base
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// What one screen shows while locked (Lock board): the clock at the top, and at the bottom the access
// terminal, which holds what the base lock's three pills held: the user and host, the keyboard layout
// and the fcitx tray item, the battery, the password field with its confirm button, sleep and power off.
// Every row shows only while its topic has data, so the lock never waits on axon. A wrong password turns
// the terminal's identity cell into the access-denied plate, the one place the theme glitches. A key
// press or the pointer moving gives the field the keyboard, as in the base lock.
MouseArea {
    id: root

    required property Base.Lock context
    property date minute: new Date()
    readonly property var fcitx: tray.data?.items.find(item => item.sni_id === "Fcitx") ?? null
    readonly property string layoutCode: input.hasData ? DomainScripts.input.currentCode(input.status, input.data.methods, input.data.current) : ""
    readonly property var batteryLook: battery.hasData ? Base.LockScripts.lock.battery(battery.data) : null
    readonly property bool batteryShown: batteryLook !== null && !(battery.status === "unconfigured" && battery.errorReason === "not_present")

    function focusField() {
        field.focusField();
    }

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    onPressed: focusField()
    onPositionChanged: focusField()
    Component.onCompleted: focusField()

    Connections {
        target: root.context

        function onFocusField() {
            root.focusField();
        }
    }

    AxonTopic {
        id: system
        name: "system"
    }

    AxonTopic {
        id: input
        name: "input"
    }

    AxonTopic {
        id: tray
        name: "tray"
    }

    AxonTopic {
        id: battery
        name: "power.battery"
    }

    LockClock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 112
        minute: root.minute
    }

    // The access terminal (Lock board .term): 880 px, cut at the top right and bottom left.
    CutFrame {
        id: terminal
        objectName: "terminal"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        width: 880
        height: 58 + body.implicitHeight + 38
        cut: 14
        cutBottomLeft: true

        // Slides up and fades in as a panel does [motion 4].
        transform: Translate {
            id: rise
        }
        ParallelAnimation {
            running: true
            NumberAnimation {
                target: rise
                property: "y"
                from: Motion.panelTravel
                to: 0
                duration: Motion.panelIn
                easing.type: Motion.panelEasing
            }
            NumberAnimation {
                target: terminal
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.panelIn
                easing.type: Motion.panelFadeEasing
            }
        }

        Item {
            id: head
            width: parent.width
            height: 58

            Item {
                id: identity
                width: 212
                height: parent.height

                Row {
                    objectName: "accessTerminal"
                    visible: !root.context.showFailure
                    anchors.verticalCenter: parent.verticalCenter
                    x: 18
                    spacing: 10

                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "shield_lock"
                        color: Neon.red
                    }

                    Lbl {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 10
                        text: "ACCESS TERMINAL"
                    }
                }

                Denied {
                    objectName: "accessDenied"
                    visible: root.context.showFailure
                    anchors.fill: parent
                    anchors.margins: 1
                }

                VRule {
                    anchors.right: parent.right
                    height: parent.height
                }
            }

            Row {
                anchors.left: identity.right
                anchors.leftMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 26

                TermCell {
                    objectName: "user"
                    visible: system.hasData
                    glyph: "account_circle"
                    label: "USER"
                    tone: "cy"
                    value: system.data?.user ?? ""
                }

                TermCell {
                    objectName: "host"
                    visible: (system.data?.hostname ?? "") !== ""
                    label: "HOST"
                    value: system.data?.hostname ?? ""
                }

                TermCell {
                    objectName: "layout"
                    visible: root.layoutCode !== ""
                    glyph: "keyboard_alt"
                    label: "LAYOUT"
                    value: root.layoutCode

                    Image {
                        objectName: "fcitx"
                        visible: root.fcitx !== null
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        sourceSize: Qt.size(20, 20)
                        source: root.fcitx?.icon.path ? `file://${root.fcitx.icon.path}` : root.fcitx?.icon.name ? `image://icon/${root.fcitx.icon.name}` : ""

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Axon.up ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (Axon.up)
                                    Axon.call("tray.activate", {
                                        item: root.fcitx.id
                                    });
                            }
                        }
                    }
                }
            }

            BatteryCell {
                objectName: "battery"
                visible: root.batteryShown
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                look: root.batteryLook
                snapshot: battery.data
            }

            Rectangle {
                anchors.bottom: parent.bottom
                x: 1
                width: parent.width - 2
                height: 1
                color: Neon.line2
            }
        }

        RowLayout {
            id: body
            anchors.top: head.bottom
            anchors.topMargin: 18
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12

            AuthField {
                id: field
                objectName: "authField"
                Layout.fillWidth: true
                context: root.context
            }

            GlyphButton {
                objectName: "confirm"
                implicitHeight: 52
                look: ({
                        tone: "hot",
                        brackets: true
                    })
                symbol: "arrow_right_alt"
                symbolSize: 26
                enabled: !root.context.unlockInProgress
                onClicked: root.context.tryUnlock()
            }

            VRule {
                Layout.preferredHeight: 52
                Layout.leftMargin: 6
                Layout.rightMargin: 6
            }

            GlyphButton {
                objectName: "sleep"
                implicitHeight: 52
                look: ({
                        tone: "quiet",
                        brackets: true
                    })
                symbol: "dark_mode"
                symbolSize: 22
                enabled: Axon.up
                onClicked: Axon.call("power.suspend", {})
            }

            GlyphButton {
                objectName: "power"
                implicitHeight: 52
                look: ({
                        tone: "quiet",
                        brackets: true
                    })
                symbol: "power_settings_new"
                symbolSize: 22
                enabled: Axon.up
                onClicked: Axon.call("power.poweroff", {})
            }
        }
    }
}
