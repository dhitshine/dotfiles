import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: btWin

    visible: Services.btMenuOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 0
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-bluetooth"
    WlrLayershell.keyboardFocus: Services.btMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        onClicked: Services.toggleBtMenu()
    }

    Item {
        focus: btWin.visible
        Keys.onEscapePressed: Services.toggleBtMenu()
    }

    // Material 3 Bluetooth Card (anchored 6px below right island)
    Rectangle {
        id: card
        width: 360
        height: Math.min(480, Math.max(220, mainCol.implicitHeight + 28))
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 6
            rightMargin: Theme.barMarginHorizontal + 4
        }
        radius: 22
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.colOutlineVariant, 0.42)
        clip: true

        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        ColumnLayout {
            id: mainCol
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 10

            // =================================================================
            // Header: Title + Scan toggle + Bluetooth Radio Switch
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: Services.btEnabled ? "󰂯" : "󰂲"
                    color: Services.btEnabled ? Theme.colPrimary : Theme.colOnSurfaceVariant
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 18
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: "Bluetooth"
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                // Scan / Discover button
                Rectangle {
                    visible: Services.btEnabled
                    implicitWidth: scanRow.implicitWidth + 16
                    implicitHeight: 28
                    radius: 14
                    color: Services.btDiscovering
                        ? Theme.colPrimaryContainer
                        : (scanMouse.containsMouse ? Theme.colSurfaceContainerHigh : Theme.colSurfaceContainer)

                    RowLayout {
                        id: scanRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: "󰑐"
                            color: Services.btDiscovering ? Theme.colPrimary : Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 13
                            renderType: Text.NativeRendering

                            RotationAnimation on rotation {
                                from: 0
                                to: 360
                                duration: 900
                                loops: Animation.Infinite
                                running: Services.btDiscovering
                            }
                        }

                        Text {
                            text: Services.btDiscovering ? "Scanning" : "Scan"
                            color: Services.btDiscovering ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: scanMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.btToggleScan()
                    }
                }

                // Material 3 Toggle Switch
                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 24
                    radius: 12
                    color: Services.btEnabled ? Theme.colPrimary : Theme.colSurfaceContainerHighest
                    border.width: Services.btEnabled ? 0 : 1
                    border.color: Theme.colOutline

                    Behavior on color { ColorAnimation { duration: 160 } }

                    Rectangle {
                        width: Services.btEnabled ? 18 : 14
                        height: width
                        radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: Services.btEnabled ? parent.width - width - 3 : 5
                        color: Services.btEnabled ? Theme.colOnPrimary : Theme.colOutline

                        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.btTogglePower()
                    }
                }
            }

            // =================================================================
            // Indeterminate Scanning Progress Bar / Divider
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                height: 2
                radius: 1
                color: Theme.alpha(Theme.colOutlineVariant, 0.35)
                clip: true

                Rectangle {
                    id: btScanBar
                    visible: Services.btDiscovering
                    width: parent.width * 0.35
                    height: parent.height
                    radius: 1
                    color: Theme.colPrimary

                    SequentialAnimation on x {
                        running: Services.btDiscovering && btWin.visible
                        loops: Animation.Infinite
                        NumberAnimation { from: -btScanBar.width; to: card.width; duration: 1100; easing.type: Easing.InOutQuad }
                    }
                }
            }

            // =================================================================
            // Disabled / Empty States
            // =================================================================
            Item {
                visible: !Services.btEnabled || Services.btDevices.length === 0
                Layout.fillWidth: true
                implicitHeight: 90

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !Services.btEnabled ? "󰂲" : "󰂯"
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 24
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !Services.btEnabled
                            ? "Bluetooth is turned off"
                            : (Services.btDiscovering ? "Scanning for nearby devices…" : "No Bluetooth devices found")
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                    }
                }
            }

            // =================================================================
            // Scrollable Bluetooth Device List
            // =================================================================
            ListView {
                id: deviceList
                visible: Services.btEnabled && Services.btDevices.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Math.min(310, contentHeight)
                Layout.maximumHeight: 330
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: Services.btDevices

                delegate: Rectangle {
                    id: devItem
                    required property var modelData
                    property bool pending: false

                    width: deviceList.width
                    implicitHeight: 50
                    radius: 14
                    color: modelData.connected
                        ? Theme.colPrimaryContainer
                        : (devMouse.containsMouse ? Theme.colSurfaceContainer : "transparent")

                    Behavior on color { ColorAnimation { duration: 130 } }

                    Connections {
                        target: devItem.modelData
                        function onConnectedChanged() {
                            devItem.pending = false
                            pendingTimer.stop()
                        }
                    }

                    Timer {
                        id: pendingTimer
                        interval: 12000
                        onTriggered: devItem.pending = false
                    }

                    MouseArea {
                        id: devMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (devItem.pending) return
                            devItem.pending = true
                            pendingTimer.restart()
                            if (devItem.modelData.connected) {
                                devItem.modelData.disconnect()
                            } else {
                                devItem.modelData.trusted = true
                                devItem.modelData.connect()
                            }
                        }
                    }

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 10

                        // Device icon badge
                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: 16
                            color: devItem.modelData.connected
                                ? Theme.alpha(Theme.colPrimary, 0.25)
                                : Theme.colSurfaceContainerHigh

                            Text {
                                anchors.centerIn: parent
                                text: Services.btIconForDevice(devItem.modelData.icon)
                                color: devItem.modelData.connected ? Theme.colPrimary : Theme.colOnSurfaceVariant
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 15
                                renderType: Text.NativeRendering
                            }
                        }

                        // Name & status
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: devItem.modelData.name || devItem.modelData.address || "Unknown device"
                                color: devItem.modelData.connected ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.weight: devItem.modelData.connected ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }

                            Text {
                                Layout.fillWidth: true
                                text: {
                                    if (devItem.pending) return devItem.modelData.connected ? "Disconnecting…" : "Connecting…"
                                    if (devItem.modelData.connected) {
                                        if (devItem.modelData.batteryAvailable) {
                                            return `Connected • ${Math.round(devItem.modelData.battery * 100)}%`
                                        }
                                        return "Connected"
                                    }
                                    if (devItem.modelData.paired) return "Paired"
                                    return "Available"
                                }
                                color: devItem.modelData.connected
                                    ? Theme.alpha(Theme.colOnPrimaryContainer, 0.8)
                                    : Theme.colOnSurfaceVariant
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                        }

                        // Forget button for paired devices
                        Rectangle {
                            visible: devItem.modelData.paired && !devItem.pending
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: 13
                            color: forgetBtMouse.containsMouse ? Theme.alpha(Theme.colError, 0.22) : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "󰆴"
                                color: forgetBtMouse.containsMouse ? Theme.colError : Theme.colOnSurfaceVariant
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 13
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: forgetBtMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: devItem.modelData.forget()
                            }
                        }

                        // Connect / Disconnect pill
                        Rectangle {
                            implicitWidth: actionLbl.implicitWidth + 16
                            implicitHeight: 24
                            radius: 12
                            color: {
                                if (devItem.modelData.connected) {
                                    return actBtMouse.containsMouse ? Theme.colPrimary : Theme.alpha(Theme.colPrimary, 0.22)
                                }
                                return actBtMouse.containsMouse ? Theme.colPrimary : Theme.colSurfaceContainerHigh
                            }

                            Text {
                                id: actionLbl
                                anchors.centerIn: parent
                                text: devItem.pending
                                    ? "…"
                                    : (devItem.modelData.connected ? "Disconnect" : "Connect")
                                color: actBtMouse.containsMouse
                                    ? Theme.colOnPrimary
                                    : (devItem.modelData.connected ? Theme.colOnPrimaryContainer : Theme.colOnSurface)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: actBtMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (devItem.pending) return
                                    devItem.pending = true
                                    pendingTimer.restart()
                                    if (devItem.modelData.connected) {
                                        devItem.modelData.disconnect()
                                    } else {
                                        devItem.modelData.trusted = true
                                        devItem.modelData.connect()
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // Footer: Blueman Manager + Done
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.colOutlineVariant, 0.30)
            }

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    implicitWidth: bmRow.implicitWidth + 18
                    implicitHeight: 28
                    radius: 14
                    color: bmMouse.containsMouse ? Theme.colSurfaceContainerHigh : Theme.colSurfaceContainer

                    RowLayout {
                        id: bmRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "󰒓"
                            color: Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 13
                        }
                        Text {
                            text: "Blueman Manager"
                            color: Theme.colOnSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: bmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Services.toggleBtMenu()
                            Services.run("blueman-manager")
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: btDoneTxt.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: btDoneMouse.containsMouse ? Theme.colPrimaryContainer : "transparent"

                    Text {
                        id: btDoneTxt
                        anchors.centerIn: parent
                        text: "Done"
                        color: Theme.colPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: btDoneMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.toggleBtMenu()
                    }
                }
            }
        }
    }
}
