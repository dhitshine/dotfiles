import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: osdWin

    visible: Services.osdVisible || osdPill.opacity > 0.01
    anchors {
        top: true
    }
    margins {
        top: 10
    }
    implicitWidth: 264
    implicitHeight: 56
    exclusiveZone: 0
    color: "transparent"
    mask: Region { item: null }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        id: osdPill
        anchors.centerIn: parent
        width: 252
        height: 48
        radius: 24
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.96)
        border.width: 1
        border.color: Services.osdMuted
            ? Theme.alpha(Theme.colError, 0.48)
            : Theme.alpha(Theme.colOutlineVariant, 0.42)

        opacity: Services.osdVisible ? 1.0 : 0.0
        scale: Services.osdVisible ? 1.0 : 0.94

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: 8
                rightMargin: 14
            }
            spacing: 10

            // Circular tonal icon badge
            Rectangle {
                implicitWidth: 32
                implicitHeight: 32
                radius: 16
                color: Services.osdMuted
                    ? Theme.colErrorContainer
                    : (Services.osdType === "brightness" ? Theme.colTertiaryContainer : Theme.colPrimaryContainer)

                Text {
                    anchors.centerIn: parent
                    text: Services.osdIcon
                    color: Services.osdMuted
                        ? Theme.colError
                        : (Services.osdType === "brightness" ? Theme.colTertiary : Theme.colPrimary)
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 15
                    renderType: Text.NativeRendering
                }
            }

            // Label + smooth M3 progress bar
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: Services.osdLabel
                        color: Theme.colOnSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: `${Services.osdValue}%`
                        color: Services.osdMuted ? Theme.colError : Theme.colOnSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                        renderType: Text.NativeRendering
                    }
                }

                // Track
                Rectangle {
                    Layout.fillWidth: true
                    height: 6
                    radius: 3
                    color: Theme.colSurfaceContainerHighest
                    clip: true

                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: parent.width * Math.max(0, Math.min(1, Services.osdValue / 100))
                        color: Services.osdMuted
                            ? Theme.colError
                            : (Services.osdType === "brightness" ? Theme.colTertiary : Theme.colPrimary)

                        Behavior on width {
                            NumberAnimation { duration: 110; easing.type: Easing.OutCubic }
                        }
                    }
                }
            }
        }
    }
}
