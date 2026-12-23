import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property string tooltipText: ""
    property color textColor: Theme.colOnSurface
    property color iconColor: textColor
    property color baseColor: "transparent"
    property color hoverColor: Theme.alpha(Theme.colOnSurface, 0.10)
    property color pressedColor: Theme.alpha(Theme.colOnSurface, 0.16)
    property bool active: false
    property color activeColor: Theme.colPrimaryContainer
    property color activeTextColor: Theme.colOnPrimaryContainer
    property bool clickable: true
    property bool mono: false
    property int horizontalPadding: 7
    property int iconSpacing: 5
    property int fontSize: Theme.fontSizeNormal
    property int iconSize: Theme.fontSizeIcon
    property int maxTextWidth: 0
    property bool hovered: mouseArea.containsMouse

    signal clicked()
    signal rightClicked()
    signal middleClicked()
    signal wheelUp()
    signal wheelDown()

    implicitWidth: contentRow.implicitWidth + horizontalPadding * 2
    implicitHeight: Theme.chipHeight
    radius: height / 2

    color: {
        if (clickable && mouseArea.pressed) return pressedColor
        if (active) return activeColor
        if (clickable && mouseArea.containsMouse) return hoverColor
        return baseColor
    }

    Behavior on color {
        ColorAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: (root.icon.length > 0 && root.text.length > 0) ? root.iconSpacing : 0

        Text {
            visible: root.icon.length > 0
            text: root.icon
            color: root.active ? root.activeTextColor : root.iconColor
            font.family: Theme.monoFontFamily
            font.pixelSize: root.iconSize
            verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }

        Text {
            visible: root.text.length > 0
            text: root.text
            color: root.active ? root.activeTextColor : root.textColor
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Font.Medium
            elide: root.maxTextWidth > 0 ? Text.ElideRight : Text.ElideNone
            Layout.maximumWidth: root.maxTextWidth > 0 ? root.maxTextWidth : -1
            verticalAlignment: Text.AlignVCenter
            renderType: Text.NativeRendering

            Behavior on color {
                ColorAnimation { duration: 140 }
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) root.clicked()
            else if (mouse.button === Qt.RightButton) root.rightClicked()
            else if (mouse.button === Qt.MiddleButton) root.middleClicked()
        }

        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) root.wheelUp()
            else if (wheel.angleDelta.y < 0) root.wheelDown()
        }
    }

    Timer {
        id: tooltipShowDelay
        interval: 300
        onTriggered: {
            if (mouseArea.containsMouse && root.tooltipText.trim().length > 0) {
                tooltipLoader.active = true
            }
        }
    }

    Timer {
        id: tooltipHideDelay
        interval: 80
        onTriggered: {
            if (!mouseArea.containsMouse) {
                tooltipLoader.active = false
            }
        }
    }

    Connections {
        target: mouseArea
        function onContainsMouseChanged() {
            if (mouseArea.containsMouse && root.tooltipText.trim().length > 0) {
                tooltipHideDelay.stop()
                if (!tooltipLoader.active) {
                    tooltipShowDelay.restart()
                }
            } else {
                tooltipShowDelay.stop()
                tooltipHideDelay.restart()
            }
        }
    }

    Loader {
        id: tooltipLoader
        active: false
        sourceComponent: PopupWindow {
            id: tipWindow
            visible: true
            color: "transparent"
            anchor {
                window: root.QsWindow.window
                item: root
                rect.x: 0
                rect.y: 0
                rect.width: root.width
                rect.height: root.height + 10
                edges: Edges.Bottom
                gravity: Edges.Bottom
            }
            mask: Region { item: null }

            implicitWidth: tipRect.implicitWidth
            implicitHeight: tipRect.implicitHeight

            Rectangle {
                id: tipRect
                implicitWidth: tipText.implicitWidth + 20
                implicitHeight: tipText.implicitHeight + 12
                radius: 10
                color: Theme.colSurfaceContainerHighest
                border.width: 1
                border.color: Theme.alpha(Theme.colOutlineVariant, 0.7)

                Text {
                    id: tipText
                    anchors.centerIn: parent
                    text: root.tooltipText
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignLeft
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
