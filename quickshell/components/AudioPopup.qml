import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: audioWin

    visible: Services.audioMenuOpen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 0
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-audio"
    WlrLayershell.keyboardFocus: Services.audioMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property string activeTab: "devices" // "devices" | "apps"

    // Click outside card to close
    MouseArea {
        anchors.fill: parent
        onClicked: Services.audioMenuOpen = false
    }

    Item {
        focus: audioWin.visible
        Keys.onEscapePressed: Services.audioMenuOpen = false
    }

    // Reusable sleek Material 3 volume slider
    component M3Slider: Item {
        id: slider
        property real value: 0.5 // 0.0 .. 1.0 (or up to maxVal)
        property real maxVal: 1.0
        property bool muted: false
        property color accentColor: Theme.colPrimary
        signal moved(real newVal)

        Layout.fillWidth: true
        implicitHeight: 24

        readonly property real clampedRatio: Math.max(0, Math.min(1, value / maxVal))

        Rectangle {
            id: track
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 8
            radius: 4
            color: Theme.colSurfaceContainerHighest

            Rectangle {
                width: Math.max(height, track.width * slider.clampedRatio)
                height: parent.height
                radius: 4
                color: slider.muted ? Theme.colError : slider.accentColor

                Behavior on width {
                    enabled: !sliderMouse.pressed
                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                }
            }
        }

        Rectangle {
            width: sliderMouse.pressed ? 16 : 14
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * slider.clampedRatio - width / 2))
            color: slider.muted ? Theme.colError : slider.accentColor
            border.width: 2
            border.color: Theme.colSurfaceContainerLow

            Behavior on width { NumberAnimation { duration: 100 } }
        }

        MouseArea {
            id: sliderMouse
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function updateFromX(mx) {
                const ratio = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                slider.moved(ratio * slider.maxVal)
            }
            onPressed: mouse => updateFromX(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) updateFromX(mouse.x)
            }
            onWheel: wheel => {
                const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                slider.moved(Math.max(0, Math.min(slider.maxVal, slider.value + step)))
            }
        }
    }

    // Main Material 3 Audio Mixer Card
    Rectangle {
        id: card
        width: 390
        height: Math.min(540, Math.max(240, mainCol.implicitHeight + 32))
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
            spacing: 12

            // =================================================================
            // Header: Title + Segmented Tab Switcher (Devices | Apps)
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: ""
                    color: Theme.colPrimary
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 16
                    renderType: Text.NativeRendering
                }

                Text {
                    Layout.fillWidth: true
                    text: "Audio Mixer"
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    implicitWidth: tabRow.implicitWidth + 6
                    implicitHeight: 28
                    radius: 14
                    color: Theme.colSurfaceContainer

                    RowLayout {
                        id: tabRow
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: [
                                { id: "devices", label: "Devices" },
                                { id: "apps", label: Services.audioAppStreams.length > 0 ? `Apps (${Services.audioAppStreams.length})` : "Apps" }
                            ]

                            delegate: Rectangle {
                                id: tabBtn
                                required property var modelData
                                readonly property bool active: audioWin.activeTab === modelData.id

                                implicitWidth: tabTxt.implicitWidth + 16
                                implicitHeight: 22
                                radius: 11
                                color: active ? Theme.colPrimary : (tabMouse.containsMouse ? Theme.colSurfaceContainerHigh : "transparent")
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Text {
                                    id: tabTxt
                                    anchors.centerIn: parent
                                    text: tabBtn.modelData.label
                                    color: tabBtn.active ? Theme.colOnPrimary : Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: tabBtn.active ? Font.DemiBold : Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: tabMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: audioWin.activeTab = tabBtn.modelData.id
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.colOutlineVariant, 0.30)
            }

            // =================================================================
            // TAB 1: DEVICES (Output + Input sliders & device switchers)
            // =================================================================
            Flickable {
                visible: audioWin.activeTab === "devices"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Math.min(370, devicesCol.implicitHeight)
                Layout.maximumHeight: 380
                contentHeight: devicesCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: devicesCol
                    width: parent.width
                    spacing: 14

                    // --- OUTPUT SECTION ---
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: 30
                                implicitHeight: 30
                                radius: 15
                                color: Services.audioMuted ? Theme.colErrorContainer : Theme.colPrimaryContainer

                                Text {
                                    anchors.centerIn: parent
                                    text: Services.volumeIcon
                                    color: Services.audioMuted ? Theme.colError : Theme.colPrimary
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 14
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.toggleNodeMute(Services.audioSink)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Output"
                                        color: Theme.colOnSurface
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: Services.audioMuted ? "Muted" : `${Services.volumePercent}%`
                                        color: Services.audioMuted ? Theme.colError : Theme.colPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }
                                }

                                M3Slider {
                                    value: (Services.audioSink?.audio?.volume ?? 0)
                                    maxVal: 1.0
                                    muted: Services.audioMuted
                                    accentColor: Theme.colPrimary
                                    onMoved: v => Services.setNodeVolume(Services.audioSink, v)
                                }
                            }
                        }

                        // Output device list
                        Repeater {
                            model: Services.audioSinks

                            delegate: Rectangle {
                                id: sinkItem
                                required property var modelData
                                readonly property bool isDefault: Services.audioSink && modelData.id === Services.audioSink.id

                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 12
                                color: isDefault
                                    ? Theme.colPrimaryContainer
                                    : (sinkMouse.containsMouse ? Theme.colSurfaceContainer : "transparent")

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 10
                                        rightMargin: 10
                                    }
                                    spacing: 8

                                    Text {
                                        text: sinkItem.isDefault ? "󰄬" : "󰓃"
                                        color: sinkItem.isDefault ? Theme.colPrimary : Theme.colOnSurfaceVariant
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: Services.nodeFriendlyName(sinkItem.modelData)
                                        color: sinkItem.isDefault ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeNormal
                                        font.weight: sinkItem.isDefault ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: sinkMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.setDefaultSink(sinkItem.modelData)
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theme.alpha(Theme.colOutlineVariant, 0.25)
                    }

                    // --- INPUT (MICROPHONE) SECTION ---
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: 30
                                implicitHeight: 30
                                radius: 15
                                color: Services.micMuted ? Theme.colErrorContainer : Theme.colSecondaryContainer

                                Text {
                                    anchors.centerIn: parent
                                    text: Services.micMuted ? "󰍭" : "󰍬"
                                    color: Services.micMuted ? Theme.colError : Theme.colSecondary
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 14
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.toggleNodeMute(Services.audioSource)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Input (Microphone)"
                                        color: Theme.colOnSurface
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: Services.micMuted ? "Muted" : `${Services.micVolumePercent}%`
                                        color: Services.micMuted ? Theme.colError : Theme.colSecondary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                    }
                                }

                                M3Slider {
                                    value: (Services.audioSource?.audio?.volume ?? 0)
                                    maxVal: 1.0
                                    muted: Services.micMuted
                                    accentColor: Theme.colSecondary
                                    onMoved: v => Services.setNodeVolume(Services.audioSource, v)
                                }
                            }
                        }

                        // Input device list
                        Repeater {
                            model: Services.audioSources

                            delegate: Rectangle {
                                id: srcItem
                                required property var modelData
                                readonly property bool isDefault: Services.audioSource && modelData.id === Services.audioSource.id

                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: 12
                                color: isDefault
                                    ? Theme.colSecondaryContainer
                                    : (srcMouse.containsMouse ? Theme.colSurfaceContainer : "transparent")

                                RowLayout {
                                    anchors {
                                        fill: parent
                                        leftMargin: 10
                                        rightMargin: 10
                                    }
                                    spacing: 8

                                    Text {
                                        text: srcItem.isDefault ? "󰄬" : "󰍬"
                                        color: srcItem.isDefault ? Theme.colPrimary : Theme.colOnSurfaceVariant
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: Services.nodeFriendlyName(srcItem.modelData)
                                        color: srcItem.isDefault ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeNormal
                                        font.weight: srcItem.isDefault ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: srcMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.setDefaultSource(srcItem.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // =================================================================
            // TAB 2: APPS (Per-app volume sliders)
            // =================================================================
            Item {
                visible: audioWin.activeTab === "apps" && Services.audioAppStreams.length === 0
                Layout.fillWidth: true
                implicitHeight: 110

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰝛"
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 24
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No apps currently playing audio"
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                    }
                }
            }

            ListView {
                visible: audioWin.activeTab === "apps" && Services.audioAppStreams.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Math.min(300, contentHeight)
                Layout.maximumHeight: 340
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: Services.audioAppStreams

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    readonly property bool appMuted: modelData?.audio?.muted ?? false
                    readonly property real appVol: modelData?.audio?.volume ?? 0

                    width: ListView.view.width
                    implicitHeight: 54
                    radius: 14
                    color: Theme.colSurfaceContainer

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 12
                        }
                        spacing: 10

                        Rectangle {
                            implicitWidth: 30
                            implicitHeight: 30
                            radius: 15
                            color: appRow.appMuted ? Theme.colErrorContainer : Theme.colPrimaryContainer

                            Text {
                                anchors.centerIn: parent
                                text: appRow.appMuted ? "󰖁" : "󰎆"
                                color: appRow.appMuted ? Theme.colError : Theme.colPrimary
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 14
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.toggleNodeMute(appRow.modelData)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true
                                    text: Services.nodeFriendlyName(appRow.modelData)
                                    color: Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeNormal
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: appRow.appMuted ? "Muted" : `${Math.round(appRow.appVol * 100)}%`
                                    color: appRow.appMuted ? Theme.colError : Theme.colOnSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                            }

                            M3Slider {
                                value: appRow.appVol
                                maxVal: 1.0
                                muted: appRow.appMuted
                                accentColor: Theme.colPrimary
                                onMoved: v => Services.setNodeVolume(appRow.modelData, v)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // Footer: Advanced Mixer (pavucontrol) + Done
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                height: 1
                color: Theme.alpha(Theme.colOutlineVariant, 0.30)
            }

            RowLayout {
                Layout.fillWidth: true

                Rectangle {
                    implicitWidth: pavuRow.implicitWidth + 18
                    implicitHeight: 28
                    radius: 14
                    color: pavuMouse.containsMouse ? Theme.colSurfaceContainerHigh : Theme.colSurfaceContainer

                    RowLayout {
                        id: pavuRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: "󰒓"
                            color: Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 13
                        }
                        Text {
                            text: "pavucontrol"
                            color: Theme.colOnSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.Medium
                        }
                    }

                    MouseArea {
                        id: pavuMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Services.audioMenuOpen = false
                            Services.run("pavucontrol")
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: doneTxt.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: doneMouse.containsMouse ? Theme.colPrimaryContainer : "transparent"

                    Text {
                        id: doneTxt
                        anchors.centerIn: parent
                        text: "Done"
                        color: Theme.colPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: doneMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.audioMenuOpen = false
                    }
                }
            }
        }
    }
}
