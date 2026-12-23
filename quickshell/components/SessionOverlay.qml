import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: sessionWin

    visible: Services.sessionMenuOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-session"
    WlrLayershell.keyboardFocus: Services.sessionMenuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property int selectedIndex: 0

    readonly property var actions: [
        {
            id: "lock",
            label: "Lock",
            icon: "󰌾",
            key: "L",
            danger: false,
            cmd: "hyprlock"
        },
        {
            id: "logout",
            label: "Logout",
            icon: "󰍃",
            key: "E",
            danger: false,
            cmd: "hyprctl eval 'hl.dispatch(hl.dsp.exit())'"
        },
        {
            id: "suspend",
            label: "Suspend",
            icon: "󰤄",
            key: "U",
            danger: false,
            cmd: "systemctl suspend"
        },
        {
            id: "hibernate",
            label: "Hibernate",
            icon: "󰋊",
            key: "H",
            danger: false,
            cmd: "systemctl hibernate"
        },
        {
            id: "reboot",
            label: "Reboot",
            icon: "󰜉",
            key: "R",
            danger: false,
            cmd: "systemctl reboot"
        },
        {
            id: "shutdown",
            label: "Shutdown",
            icon: "",
            key: "S",
            danger: true,
            cmd: "systemctl poweroff"
        }
    ]

    function triggerAction(act) {
        if (!act) return
        Services.sessionMenuOpen = false
        Services.run(act.cmd)
    }

    onVisibleChanged: {
        if (visible) selectedIndex = 0
    }

    // Scrim backdrop — click outside to dismiss
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.colSurface, 0.72)

        MouseArea {
            anchors.fill: parent
            onClicked: Services.sessionMenuOpen = false
        }
    }

    // Keyboard navigation & direct key shortcuts (L, E, U, H, R, S, Arrows, Enter, Esc)
    Item {
        focus: sessionWin.visible
        Keys.onEscapePressed: Services.sessionMenuOpen = false
        Keys.onReturnPressed: sessionWin.triggerAction(sessionWin.actions[sessionWin.selectedIndex])
        Keys.onLeftPressed: sessionWin.selectedIndex = (sessionWin.selectedIndex + 5) % 6
        Keys.onRightPressed: sessionWin.selectedIndex = (sessionWin.selectedIndex + 1) % 6
        Keys.onUpPressed: sessionWin.selectedIndex = (sessionWin.selectedIndex + 3) % 6
        Keys.onDownPressed: sessionWin.selectedIndex = (sessionWin.selectedIndex + 3) % 6
        Keys.onPressed: event => {
            if (event.key === Qt.Key_L) sessionWin.triggerAction(sessionWin.actions[0])
            else if (event.key === Qt.Key_E) sessionWin.triggerAction(sessionWin.actions[1])
            else if (event.key === Qt.Key_U) sessionWin.triggerAction(sessionWin.actions[2])
            else if (event.key === Qt.Key_H) sessionWin.triggerAction(sessionWin.actions[3])
            else if (event.key === Qt.Key_R) sessionWin.triggerAction(sessionWin.actions[4])
            else if (event.key === Qt.Key_S) sessionWin.triggerAction(sessionWin.actions[5])
        }
    }

    // Centered iNiR Material 3 Session Screen
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 24

        // Clock & date header
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Services.timeText
                color: Theme.colOnSurface
                font.family: Theme.fontFamily
                font.pixelSize: 48
                font.weight: Font.Bold
                renderType: Text.NativeRendering
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Services.fullDateTooltip
                color: Theme.colOnSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }
        }

        // 3x2 Material 3 Action Grid
        GridLayout {
            Layout.alignment: Qt.AlignHCenter
            columns: 3
            columnSpacing: 14
            rowSpacing: 14

            Repeater {
                model: sessionWin.actions

                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    required property int index

                    readonly property bool highlighted: sessionWin.selectedIndex === index || tileMouse.containsMouse

                    implicitWidth: 156
                    implicitHeight: 132
                    radius: 26
                    scale: tileMouse.pressed ? 0.96 : (highlighted ? 1.03 : 1.0)
                    color: {
                        if (highlighted) {
                            return modelData.danger ? Theme.colErrorContainer : Theme.colPrimaryContainer
                        }
                        return Theme.alpha(Theme.colSurfaceContainerLow, 0.95)
                    }
                    border.width: highlighted ? 2 : 1
                    border.color: {
                        if (highlighted) {
                            return modelData.danger ? Theme.colError : Theme.colPrimary
                        }
                        return Theme.alpha(Theme.colOutlineVariant, 0.35)
                    }

                    Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    // Keybind hint pill (top-right)
                    Rectangle {
                        anchors {
                            top: parent.top
                            right: parent.right
                            margins: 12
                        }
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: 8
                        color: tile.highlighted
                            ? Theme.alpha(tile.modelData.danger ? Theme.colError : Theme.colPrimary, 0.24)
                            : Theme.colSurfaceContainerHigh

                        Text {
                            anchors.centerIn: parent
                            text: tile.modelData.key
                            color: tile.highlighted
                                ? (tile.modelData.danger ? Theme.colOnErrorContainer : Theme.colOnPrimaryContainer)
                                : Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            renderType: Text.NativeRendering
                        }
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: tile.modelData.icon
                            color: {
                                if (tile.highlighted) {
                                    return tile.modelData.danger ? Theme.colError : Theme.colPrimary
                                }
                                return tile.modelData.danger ? Theme.colError : Theme.colOnSurface
                            }
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 32
                            renderType: Text.NativeRendering

                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: tile.modelData.label
                            color: {
                                if (tile.highlighted) {
                                    return tile.modelData.danger ? Theme.colOnErrorContainer : Theme.colOnPrimaryContainer
                                }
                                return Theme.colOnSurface
                            }
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: sessionWin.selectedIndex = tile.index
                        onClicked: sessionWin.triggerAction(tile.modelData)
                    }
                }
            }
        }

        // Bottom hint pill
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: hintText.implicitWidth + 28
            implicitHeight: 30
            radius: 15
            color: Theme.alpha(Theme.colSurfaceContainerLow, 0.9)
            border.width: 1
            border.color: Theme.alpha(Theme.colOutlineVariant, 0.3)

            Text {
                id: hintText
                anchors.centerIn: parent
                text: "Arrows + Enter or press L / E / U / H / R / S • Esc to cancel"
                color: Theme.colOnSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                renderType: Text.NativeRendering
            }
        }
    }
}
