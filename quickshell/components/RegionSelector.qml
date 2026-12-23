import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: regionWin

    visible: Services.regionSelectorOpen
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
    WlrLayershell.namespace: "quickshell-region-selector"
    WlrLayershell.keyboardFocus: Services.regionSelectorOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property bool dragging: false
    property real startX: 0
    property real startY: 0
    property real endX: 0
    property real endY: 0

    readonly property real selX: Math.min(startX, endX)
    readonly property real selY: Math.min(startY, endY)
    readonly property real selW: Math.abs(endX - startX)
    readonly property real selH: Math.abs(endY - startY)
    readonly property bool hasSelection: dragging && selW > 4 && selH > 4

    onVisibleChanged: {
        if (visible) {
            dragging = false
            startX = 0; startY = 0; endX = 0; endY = 0
        }
    }

    // Keyboard shortcuts: Esc to cancel, F for fullscreen, 1-4 to switch mode
    Item {
        focus: regionWin.visible
        Keys.onEscapePressed: Services.regionSelectorOpen = false
        Keys.onPressed: event => {
            if (event.key === Qt.Key_F) {
                Services.executeRegionCapture(0, 0, regionWin.width, regionWin.height, Services.regionMode)
            } else if (event.key === Qt.Key_1) {
                Services.regionMode = "save"
            } else if (event.key === Qt.Key_2) {
                Services.regionMode = "copy"
            } else if (event.key === Qt.Key_3) {
                Services.regionMode = "edit"
            } else if (event.key === Qt.Key_4) {
                Services.regionMode = "ocr"
            }
        }
    }

    // Frozen screen background
    Image {
        id: frozenBg
        anchors.fill: parent
        cache: false
        asynchronous: false
        source: Services.regionSelectorOpen ? ("file://" + Services.regionFreezePath + "?seq=" + Services.regionFreezeSeq) : ""
        fillMode: Image.PreserveAspectCrop
    }

    // Dimmed overlay outside the selection (4 rects when dragging, 1 full rect before drag)
    Rectangle {
        visible: !regionWin.hasSelection
        anchors.fill: parent
        color: Theme.alpha(Theme.colSurface, 0.48)
    }

    // Top scrim
    Rectangle {
        visible: regionWin.hasSelection
        x: 0; y: 0
        width: parent.width
        height: regionWin.selY
        color: Theme.alpha(Theme.colSurface, 0.52)
    }
    // Bottom scrim
    Rectangle {
        visible: regionWin.hasSelection
        x: 0; y: regionWin.selY + regionWin.selH
        width: parent.width
        height: Math.max(0, parent.height - (regionWin.selY + regionWin.selH))
        color: Theme.alpha(Theme.colSurface, 0.52)
    }
    // Left scrim
    Rectangle {
        visible: regionWin.hasSelection
        x: 0; y: regionWin.selY
        width: regionWin.selX
        height: regionWin.selH
        color: Theme.alpha(Theme.colSurface, 0.52)
    }
    // Right scrim
    Rectangle {
        visible: regionWin.hasSelection
        x: regionWin.selX + regionWin.selW; y: regionWin.selY
        width: Math.max(0, parent.width - (regionWin.selX + regionWin.selW))
        height: regionWin.selH
        color: Theme.alpha(Theme.colSurface, 0.52)
    }

    // Selection border + dimensions badge
    Rectangle {
        visible: regionWin.hasSelection
        x: regionWin.selX
        y: regionWin.selY
        width: regionWin.selW
        height: regionWin.selH
        color: "transparent"
        border.width: 2
        border.color: Theme.colPrimary
        radius: 4

        // Live dimensions pill
        Rectangle {
            x: 0
            y: regionWin.selY > 34 ? -32 : 8
            implicitWidth: dimTxt.implicitWidth + 16
            implicitHeight: 24
            radius: 12
            color: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
            border.width: 1
            border.color: Theme.alpha(Theme.colPrimary, 0.45)

            Text {
                id: dimTxt
                anchors.centerIn: parent
                text: `${Math.round(regionWin.selW)} × ${Math.round(regionWin.selH)}`
                color: Theme.colOnSurface
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                renderType: Text.NativeRendering
            }
        }
    }

    // Drag-to-select MouseArea
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
                Services.regionSelectorOpen = false
                return
            }
            regionWin.startX = mouse.x
            regionWin.startY = mouse.y
            regionWin.endX = mouse.x
            regionWin.endY = mouse.y
            regionWin.dragging = true
        }

        onPositionChanged: mouse => {
            if (regionWin.dragging) {
                regionWin.endX = Math.max(0, Math.min(regionWin.width, mouse.x))
                regionWin.endY = Math.max(0, Math.min(regionWin.height, mouse.y))
            }
        }

        onReleased: mouse => {
            if (mouse.button !== Qt.LeftButton || !regionWin.dragging) return
            regionWin.dragging = false
            if (regionWin.selW >= 6 && regionWin.selH >= 6) {
                Services.executeRegionCapture(
                    regionWin.selX,
                    regionWin.selY,
                    regionWin.selW,
                    regionWin.selH,
                    Services.regionMode
                )
            }
        }
    }

    // Top helper hint pill (fades out while dragging)
    Rectangle {
        visible: !regionWin.hasSelection
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: 18
        }
        implicitWidth: topHintTxt.implicitWidth + 28
        implicitHeight: 32
        radius: 16
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
        border.width: 1
        border.color: Theme.alpha(Theme.colOutlineVariant, 0.4)

        Text {
            id: topHintTxt
            anchors.centerIn: parent
            text: "Drag to capture region • F for fullscreen • Right-click or Esc to cancel"
            color: Theme.colOnSurface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
            font.weight: Font.Medium
            renderType: Text.NativeRendering
        }
    }

    // Floating Material 3 Bottom Action Toolbar
    Rectangle {
        visible: !regionWin.hasSelection
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
            bottomMargin: 28
        }
        implicitWidth: barRow.implicitWidth + 14
        implicitHeight: 46
        radius: 23
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.96)
        border.width: 1
        border.color: Theme.alpha(Theme.colOutlineVariant, 0.42)

        // Prevent clicks on toolbar from starting a drag
        MouseArea {
            anchors.fill: parent
            onPressed: mouse => mouse.accepted = true
        }

        RowLayout {
            id: barRow
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: [
                    { id: "save", icon: "󰆓", label: "Save & Copy" },
                    { id: "copy", icon: "󰆏", label: "Copy" },
                    { id: "edit", icon: "󰏫", label: "Edit" },
                    { id: "ocr",  icon: "󰊄", label: "OCR" }
                ]

                delegate: Rectangle {
                    id: actPill
                    required property var modelData
                    readonly property bool active: Services.regionMode === modelData.id

                    implicitWidth: actPillRow.implicitWidth + 20
                    implicitHeight: 34
                    radius: 17
                    color: active
                        ? Theme.colPrimary
                        : (actMouse.containsMouse ? Theme.colSurfaceContainerHigh : "transparent")

                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        id: actPillRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: actPill.modelData.icon
                            color: actPill.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 14
                            renderType: Text.NativeRendering
                        }

                        Text {
                            text: actPill.modelData.label
                            color: actPill.active ? Theme.colOnPrimary : Theme.colOnSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeNormal
                            font.weight: actPill.active ? Font.DemiBold : Font.Medium
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.regionMode = actPill.modelData.id
                    }
                }
            }

            Rectangle {
                implicitWidth: 1
                implicitHeight: 20
                color: Theme.alpha(Theme.colOutlineVariant, 0.4)
                Layout.leftMargin: 3
                Layout.rightMargin: 3
            }

            // Fullscreen capture button
            Rectangle {
                implicitWidth: fullRow.implicitWidth + 18
                implicitHeight: 34
                radius: 17
                color: fullMouse.containsMouse ? Theme.colSecondaryContainer : "transparent"

                RowLayout {
                    id: fullRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: "󰊓"
                        color: Theme.colOnSurface
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 14
                    }
                    Text {
                        text: "Fullscreen"
                        color: Theme.colOnSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: fullMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.executeRegionCapture(0, 0, regionWin.width, regionWin.height, Services.regionMode)
                }
            }

            // Cancel button
            Rectangle {
                implicitWidth: 34
                implicitHeight: 34
                radius: 17
                color: cancelSnipMouse.containsMouse ? Theme.alpha(Theme.colError, 0.22) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "󰅖"
                    color: cancelSnipMouse.containsMouse ? Theme.colError : Theme.colOnSurfaceVariant
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 14
                }

                MouseArea {
                    id: cancelSnipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.regionSelectorOpen = false
                }
            }
        }
    }
}
