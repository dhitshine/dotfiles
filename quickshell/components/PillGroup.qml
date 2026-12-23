import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: root

    property color containerColor: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
    property color borderColor: Theme.alpha(Theme.colOutlineVariant, 0.28)
    property int borderWidth: 1
    property int pillHeight: Theme.islandHeight
    property int horizontalPadding: 5
    property int innerSpacing: Theme.groupSpacing
    default property alias content: row.data

    implicitWidth: row.implicitWidth + horizontalPadding * 2
    implicitHeight: pillHeight
    radius: height / 2
    color: containerColor
    border.width: borderWidth
    border.color: borderColor

    Behavior on color {
        ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
        ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: root.innerSpacing
    }
}
