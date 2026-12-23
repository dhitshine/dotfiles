import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: popupWin

    visible: Services.wifiMenuOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 0
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-wifi"
    WlrLayershell.keyboardFocus: Services.wifiMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property string expandedSsid: ""
    property bool showPassword: false

    onVisibleChanged: {
        if (!visible) {
            expandedSsid = ""
            showPassword = false
        }
    }

    // Click outside the card to close
    MouseArea {
        anchors.fill: parent
        onClicked: Services.wifiMenuOpen = false
    }

    // Handle Escape key
    Item {
        focus: popupWin.visible
        Keys.onEscapePressed: Services.wifiMenuOpen = false
    }

    // Material 3 Wi-Fi Dialog Card (anchored cleanly below right island)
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

        // Prevent clicks inside card from closing overlay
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
            // Header: Title + Refresh + Wi-Fi Toggle Switch
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "󰤨"
                    color: Services.wifiEnabled ? Theme.colPrimary : Theme.colOnSurfaceVariant
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 18
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: "Connect to Wi-Fi"
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                // Rescan button
                Rectangle {
                    implicitWidth: 30
                    implicitHeight: 30
                    radius: 15
                    visible: Services.wifiEnabled
                    color: refreshMouse.containsMouse ? Theme.colSurfaceContainerHigh : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "󰑐"
                        color: Services.wifiScanning ? Theme.colPrimary : Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 15
                        renderType: Text.NativeRendering

                        RotationAnimation on rotation {
                            from: 0
                            to: 360
                            duration: 900
                            loops: Animation.Infinite
                            running: Services.wifiScanning
                        }
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.scanWifi(true)
                    }
                }

                // Material 3 Toggle Switch for Wi-Fi radio
                Rectangle {
                    id: wifiSwitch
                    implicitWidth: 44
                    implicitHeight: 24
                    radius: 12
                    color: Services.wifiEnabled ? Theme.colPrimary : Theme.colSurfaceContainerHighest
                    border.width: Services.wifiEnabled ? 0 : 1
                    border.color: Theme.colOutline

                    Behavior on color { ColorAnimation { duration: 160 } }

                    Rectangle {
                        width: Services.wifiEnabled ? 18 : 14
                        height: width
                        radius: width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: Services.wifiEnabled ? parent.width - width - 3 : 5
                        color: Services.wifiEnabled ? Theme.colOnPrimary : Theme.colOutline

                        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.toggleWifiRadio()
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
                    id: scanBar
                    visible: Services.wifiScanning
                    width: parent.width * 0.35
                    height: parent.height
                    radius: 1
                    color: Theme.colPrimary

                    SequentialAnimation on x {
                        running: Services.wifiScanning && popupWin.visible
                        loops: Animation.Infinite
                        NumberAnimation { from: -scanBar.width; to: card.width; duration: 1100; easing.type: Easing.InOutQuad }
                    }
                }
            }

            // =================================================================
            // Error Banner (if connection failed)
            // =================================================================
            Rectangle {
                visible: Services.wifiError.length > 0
                Layout.fillWidth: true
                implicitHeight: errRow.implicitHeight + 12
                radius: 12
                color: Theme.colErrorContainer

                RowLayout {
                    id: errRow
                    anchors {
                        fill: parent
                        leftMargin: 10
                        rightMargin: 8
                        topMargin: 6
                        bottomMargin: 6
                    }
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: Services.wifiError
                        color: Theme.colOnErrorContainer
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        wrapMode: Text.Wrap
                        renderType: Text.NativeRendering
                    }

                    Text {
                        text: "󰅖"
                        color: Theme.colOnErrorContainer
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 13
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.wifiError = ""
                        }
                    }
                }
            }

            // =================================================================
            // Empty / Disabled States
            // =================================================================
            Item {
                visible: !Services.wifiEnabled || Services.wifiNetworks.length === 0
                Layout.fillWidth: true
                implicitHeight: 90

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !Services.wifiEnabled ? "󰖪" : (Services.wifiScanning ? "󰤨" : "󰤯")
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 24
                        renderType: Text.NativeRendering
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: !Services.wifiEnabled
                            ? "Wi-Fi is turned off"
                            : (Services.wifiScanning ? "Scanning for networks…" : "No Wi-Fi networks found")
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        renderType: Text.NativeRendering
                    }
                }
            }

            // =================================================================
            // Scrollable Wi-Fi Network List
            // =================================================================
            ListView {
                id: networkList
                visible: Services.wifiEnabled && Services.wifiNetworks.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Math.min(300, contentHeight)
                Layout.maximumHeight: 320
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: Services.wifiNetworks

                delegate: Rectangle {
                    id: netItem
                    required property var modelData

                    readonly property bool isBusy: Services.wifiBusySsid === modelData.ssid
                    readonly property bool isExpanded: popupWin.expandedSsid === modelData.ssid

                    width: networkList.width
                    implicitHeight: itemCol.implicitHeight + 14
                    radius: 14
                    color: {
                        if (modelData.active) return Theme.colPrimaryContainer
                        if (isExpanded) return Theme.colSurfaceContainerHigh
                        if (rowMouse.containsMouse) return Theme.colSurfaceContainer
                        return "transparent"
                    }

                    Behavior on color { ColorAnimation { duration: 130 } }

                    // Main row click area (behind action buttons)
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (netItem.isBusy) return
                            if (netItem.modelData.active) return
                            if (netItem.modelData.saved || !netItem.modelData.secured) {
                                popupWin.expandedSsid = ""
                                Services.connectWifi(netItem.modelData.ssid, "")
                            } else {
                                popupWin.expandedSsid = netItem.isExpanded ? "" : netItem.modelData.ssid
                                popupWin.showPassword = false
                            }
                        }
                    }

                    ColumnLayout {
                        id: itemCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 8
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Signal icon
                            Text {
                                text: Services.wifiIconForSignal(netItem.modelData.signal)
                                color: netItem.modelData.active ? Theme.colPrimary : Theme.colOnSurfaceVariant
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            // SSID & status subtext
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: netItem.modelData.ssid
                                    color: netItem.modelData.active ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: netItem.modelData.active ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    visible: text.length > 0
                                    Layout.fillWidth: true
                                    text: {
                                        if (netItem.isBusy) return "Working…"
                                        if (netItem.modelData.active) {
                                            return Services.netIp ? `Connected • ${Services.netIp.split("/")[0]}` : "Connected"
                                        }
                                        if (netItem.modelData.saved) return "Saved"
                                        return ""
                                    }
                                    color: netItem.modelData.active
                                        ? Theme.alpha(Theme.colOnPrimaryContainer, 0.8)
                                        : Theme.colOnSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }
                            }

                            // Lock icon for secured networks
                            Text {
                                visible: netItem.modelData.secured && !netItem.modelData.active
                                text: ""
                                color: Theme.colOnSurfaceVariant
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 11
                                renderType: Text.NativeRendering
                            }

                            // Forget button for saved networks
                            Rectangle {
                                visible: netItem.modelData.saved && !netItem.isBusy
                                implicitWidth: 26
                                implicitHeight: 26
                                radius: 13
                                color: forgetMouse.containsMouse ? Theme.alpha(Theme.colError, 0.22) : "transparent"

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰆴"
                                    color: forgetMouse.containsMouse ? Theme.colError : Theme.colOnSurfaceVariant
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: forgetMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.forgetWifi(netItem.modelData.ssid)
                                }
                            }

                            // Disconnect button for active network
                            Rectangle {
                                visible: netItem.modelData.active && !netItem.isBusy
                                implicitWidth: discLabel.implicitWidth + 16
                                implicitHeight: 24
                                radius: 12
                                color: discMouse.containsMouse
                                    ? Theme.colPrimary
                                    : Theme.alpha(Theme.colPrimary, 0.22)

                                Text {
                                    id: discLabel
                                    anchors.centerIn: parent
                                    text: "Disconnect"
                                    color: discMouse.containsMouse ? Theme.colOnPrimary : Theme.colOnPrimaryContainer
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: discMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.disconnectWifi(netItem.modelData.ssid)
                                }
                            }
                        }

                        // Inline Password Prompt for unsaved secured networks
                        ColumnLayout {
                            visible: netItem.isExpanded
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 10
                                color: Theme.colSurfaceContainerLowest
                                border.width: 1
                                border.color: passInput.activeFocus ? Theme.colPrimary : Theme.alpha(Theme.colOutlineVariant, 0.5)

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 10
                                        rightMargin: 8
                                    }
                                    spacing: 6

                                    TextInput {
                                        id: passInput
                                        Layout.fillWidth: true
                                        color: Theme.colOnSurface
                                        selectionColor: Theme.colPrimaryContainer
                                        selectedTextColor: Theme.colOnPrimaryContainer
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 12
                                        echoMode: popupWin.showPassword ? TextInput.Normal : TextInput.Password
                                        clip: true
                                        focus: netItem.isExpanded

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: passInput.text.length === 0
                                            text: "Enter password…"
                                            color: Theme.colOnSurfaceVariant
                                            font: passInput.font
                                        }

                                        Keys.onReturnPressed: {
                                            if (passInput.text.length > 0) {
                                                const pw = passInput.text
                                                passInput.text = ""
                                                popupWin.expandedSsid = ""
                                                Services.connectWifi(netItem.modelData.ssid, pw)
                                            }
                                        }
                                        Keys.onEscapePressed: {
                                            passInput.text = ""
                                            popupWin.expandedSsid = ""
                                        }
                                    }

                                    Text {
                                        text: popupWin.showPassword ? "󰈉" : "󰈈"
                                        color: Theme.colOnSurfaceVariant
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: 14
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: popupWin.showPassword = !popupWin.showPassword
                                        }
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    implicitWidth: cancelTxt.implicitWidth + 18
                                    implicitHeight: 26
                                    radius: 13
                                    color: cancelMouse.containsMouse ? Theme.colSurfaceContainerHighest : "transparent"

                                    Text {
                                        id: cancelTxt
                                        anchors.centerIn: parent
                                        text: "Cancel"
                                        color: Theme.colOnSurfaceVariant
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                    }
                                    MouseArea {
                                        id: cancelMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            passInput.text = ""
                                            popupWin.expandedSsid = ""
                                        }
                                    }
                                }

                                Rectangle {
                                    implicitWidth: connTxt.implicitWidth + 20
                                    implicitHeight: 26
                                    radius: 13
                                    color: passInput.text.length > 0 ? Theme.colPrimary : Theme.colSurfaceContainerHighest

                                    Text {
                                        id: connTxt
                                        anchors.centerIn: parent
                                        text: "Connect"
                                        color: passInput.text.length > 0 ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: passInput.text.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (passInput.text.length > 0) {
                                                const pw = passInput.text
                                                passInput.text = ""
                                                popupWin.expandedSsid = ""
                                                Services.connectWifi(netItem.modelData.ssid, pw)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // Footer: Settings (nm-connection-editor) & Close
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.colOutlineVariant, 0.30)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    implicitWidth: advRow.implicitWidth + 18
                    implicitHeight: 28
                    radius: 14
                    color: advMouse.containsMouse ? Theme.colSurfaceContainerHigh : Theme.colSurfaceContainer

                    RowLayout {
                        id: advRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "󰒓"
                            color: Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 13
                        }
                        Text {
                            text: "Network Settings"
                            color: Theme.colOnSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: advMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Services.wifiMenuOpen = false
                            Services.run("nm-connection-editor")
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: closeTxt.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: closeMouse.containsMouse ? Theme.colPrimaryContainer : "transparent"

                    Text {
                        id: closeTxt
                        anchors.centerIn: parent
                        text: "Done"
                        color: Theme.colPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.wifiMenuOpen = false
                    }
                }
            }
        }
    }
}
