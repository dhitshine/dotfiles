import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: wallWin

    visible: Services.wallpaperMenuOpen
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
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: Services.wallpaperMenuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string searchQuery: ""
    property int selectedIndex: 0

    readonly property var filteredWallpapers: {
        const q = searchQuery.trim().toLowerCase()
        const all = Services.wallpapers ?? []
        if (q.length === 0) return all
        return all.filter(w => w.name.toLowerCase().includes(q))
    }

    onVisibleChanged: {
        if (visible) {
            searchQuery = ""
            const idx = filteredWallpapers.findIndex(w => w.path === Services.currentWallpaper)
            selectedIndex = idx >= 0 ? idx : 0
        }
    }

    onFilteredWallpapersChanged: {
        if (selectedIndex >= filteredWallpapers.length) {
            selectedIndex = Math.max(0, filteredWallpapers.length - 1)
        }
    }

    function applySelected() {
        const list = filteredWallpapers
        if (list.length === 0) return
        const idx = Math.max(0, Math.min(list.length - 1, selectedIndex))
        Services.applyWallpaper(list[idx].path)
    }

    function pickRandom() {
        const list = filteredWallpapers
        if (list.length === 0) return
        const idx = Math.floor(Math.random() * list.length)
        selectedIndex = idx
        Services.applyWallpaper(list[idx].path)
    }

    // Subtle scrim + click outside to close
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.colSurface, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: Services.wallpaperMenuOpen = false
        }
    }

    // Keyboard navigation
    Item {
        id: keyRoot
        focus: wallWin.visible && !searchInput.activeFocus
        Keys.onEscapePressed: Services.wallpaperMenuOpen = false
        Keys.onReturnPressed: wallWin.applySelected()
        Keys.onLeftPressed: {
            if (wallWin.selectedIndex > 0) wallWin.selectedIndex--
        }
        Keys.onRightPressed: {
            if (wallWin.selectedIndex < wallWin.filteredWallpapers.length - 1) wallWin.selectedIndex++
        }
        Keys.onUpPressed: {
            if (Services.wallpaperMode === "grid") {
                wallWin.selectedIndex = Math.max(0, wallWin.selectedIndex - 4)
            } else if (wallWin.selectedIndex > 0) {
                wallWin.selectedIndex--
            }
        }
        Keys.onDownPressed: {
            if (Services.wallpaperMode === "grid") {
                wallWin.selectedIndex = Math.min(wallWin.filteredWallpapers.length - 1, wallWin.selectedIndex + 4)
            } else if (wallWin.selectedIndex < wallWin.filteredWallpapers.length - 1) {
                wallWin.selectedIndex++
            }
        }
    }

    // Main Material 3 Wallpaper Container
    Rectangle {
        id: container
        anchors.centerIn: parent
        width: Services.wallpaperMode === "grid" ? 960 : 1220
        height: Services.wallpaperMode === "grid" ? 580 : 390
        radius: 26
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.97)
        border.width: 1
        border.color: Theme.alpha(Theme.colOutlineVariant, 0.42)
        clip: true

        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Swallow clicks inside the card
        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 18
            }
            spacing: 14

            // =================================================================
            // HEADER: Title | Visual Mode Switcher | Search | Random | Close
            // =================================================================
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    text: "󰸉"
                    color: Theme.colPrimary
                    font.family: Theme.monoFontFamily
                    font.pixelSize: 18
                    renderType: Text.NativeRendering
                }

                Text {
                    text: "Wallpapers"
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                // Segmented M3 Visual Mode Switcher: Grid | Coverflow | Skew
                Rectangle {
                    implicitWidth: modeRow.implicitWidth + 8
                    implicitHeight: 32
                    radius: 16
                    color: Theme.colSurfaceContainer
                    border.width: 1
                    border.color: Theme.alpha(Theme.colOutlineVariant, 0.28)
                    Layout.leftMargin: 8

                    RowLayout {
                        id: modeRow
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: [
                                { id: "grid", icon: "󰕰", label: "Grid" },
                                { id: "coverflow", icon: "󰋩", label: "Coverflow" },
                                { id: "skew", icon: "󰄶", label: "Skew" }
                            ]

                            delegate: Rectangle {
                                id: modeBtn
                                required property var modelData
                                readonly property bool active: Services.wallpaperMode === modelData.id

                                implicitWidth: modeBtnRow.implicitWidth + 18
                                implicitHeight: 24
                                radius: 12
                                color: active
                                    ? Theme.colPrimary
                                    : (modeMouse.containsMouse ? Theme.colSurfaceContainerHigh : "transparent")

                                Behavior on color { ColorAnimation { duration: 150 } }

                                RowLayout {
                                    id: modeBtnRow
                                    anchors.centerIn: parent
                                    spacing: 5

                                    Text {
                                        text: modeBtn.modelData.icon
                                        color: modeBtn.active ? Theme.colOnPrimary : Theme.colOnSurfaceVariant
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: 12
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: modeBtn.modelData.label
                                        color: modeBtn.active ? Theme.colOnPrimary : Theme.colOnSurface
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: modeBtn.active ? Font.DemiBold : Font.Medium
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: modeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.wallpaperMode = modeBtn.modelData.id
                                }
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Search pill
                Rectangle {
                    implicitWidth: 210
                    implicitHeight: 32
                    radius: 16
                    color: Theme.colSurfaceContainer
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.colPrimary : Theme.alpha(Theme.colOutlineVariant, 0.3)

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 6

                        Text {
                            text: ""
                            color: Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 12
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: Theme.colOnSurface
                            selectionColor: Theme.colPrimaryContainer
                            selectedTextColor: Theme.colOnPrimaryContainer
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            clip: true
                            text: wallWin.searchQuery
                            onTextChanged: wallWin.searchQuery = text

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: "Filter wallpapers…"
                                color: Theme.colOnSurfaceVariant
                                font: searchInput.font
                            }

                            Keys.onEscapePressed: {
                                if (text.length > 0) text = ""
                                else Services.wallpaperMenuOpen = false
                            }
                            Keys.onReturnPressed: wallWin.applySelected()
                        }
                    }
                }

                // Random wallpaper button
                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    color: randMouse.containsMouse ? Theme.colPrimaryContainer : Theme.colSurfaceContainer

                    Text {
                        anchors.centerIn: parent
                        text: "󰒟"
                        color: randMouse.containsMouse ? Theme.colPrimary : Theme.colOnSurface
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 15
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: randMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: wallWin.pickRandom()
                    }
                }

                // Close button
                Rectangle {
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: 16
                    color: closeWallMouse.containsMouse ? Theme.alpha(Theme.colError, 0.22) : Theme.colSurfaceContainer

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        color: closeWallMouse.containsMouse ? Theme.colError : Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 14
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: closeWallMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.wallpaperMenuOpen = false
                    }
                }
            }

            // =================================================================
            // MODE 1: GRID BROWSER
            // =================================================================
            GridView {
                id: gridView
                visible: Services.wallpaperMode === "grid"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: Math.floor(width / 4)
                cellHeight: 152
                boundsBehavior: Flickable.StopAtBounds
                model: wallWin.filteredWallpapers
                currentIndex: wallWin.selectedIndex

                delegate: Item {
                    id: gridCell
                    required property var modelData
                    required property int index

                    width: gridView.cellWidth
                    height: gridView.cellHeight

                    readonly property bool isSelected: wallWin.selectedIndex === index
                    readonly property bool isCurrent: Services.currentWallpaper === modelData.path

                    Rectangle {
                        anchors {
                            fill: parent
                            margins: 6
                        }
                        radius: 16
                        color: Theme.colSurfaceContainer
                        border.width: isCurrent ? 2.5 : (isSelected || gridMouse.containsMouse ? 2 : 1)
                        border.color: isCurrent
                            ? Theme.colPrimary
                            : (isSelected || gridMouse.containsMouse
                                ? Theme.colSecondary
                                : Theme.alpha(Theme.colOutlineVariant, 0.25))
                        clip: true

                        Image {
                            anchors.fill: parent
                            anchors.margins: 2
                            source: "file://" + gridCell.modelData.path
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            sourceSize.width: 360
                            sourceSize.height: 225
                            smooth: true
                        }

                        // Active checkmark pill
                        Rectangle {
                            visible: gridCell.isCurrent
                            anchors {
                                top: parent.top
                                right: parent.right
                                margins: 8
                            }
                            implicitWidth: 24
                            implicitHeight: 24
                            radius: 12
                            color: Theme.colPrimary

                            Text {
                                anchors.centerIn: parent
                                text: "󰄬"
                                color: Theme.colOnPrimary
                                font.family: Theme.monoFontFamily
                                font.pixelSize: 13
                            }
                        }

                        // Filename caption bar
                        Rectangle {
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                            }
                            height: 28
                            color: Theme.alpha(Theme.colSurface, 0.78)

                            Text {
                                anchors {
                                    fill: parent
                                    leftMargin: 10
                                    rightMargin: 10
                                }
                                text: gridCell.modelData.name
                                color: Theme.colOnSurface
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: gridMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: wallWin.selectedIndex = gridCell.index
                            onClicked: {
                                wallWin.selectedIndex = gridCell.index
                                Services.applyWallpaper(gridCell.modelData.path)
                            }
                        }
                    }
                }
            }

            // =================================================================
            // MODE 2: COVERFLOW CAROUSEL
            // =================================================================
            Item {
                visible: Services.wallpaperMode === "coverflow"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: coverflowList
                    anchors.fill: parent
                    orientation: ListView.Horizontal
                    spacing: 14
                    highlightRangeMode: ListView.StrictlyEnforceRange
                    preferredHighlightBegin: (width - 360) / 2
                    preferredHighlightEnd: (width + 360) / 2
                    highlightMoveDuration: 260
                    boundsBehavior: Flickable.StopAtBounds
                    model: wallWin.filteredWallpapers
                    currentIndex: wallWin.selectedIndex

                    onCurrentIndexChanged: {
                        if (Services.wallpaperMode === "coverflow" && currentIndex >= 0) {
                            wallWin.selectedIndex = currentIndex
                        }
                    }

                    delegate: Item {
                        id: cfItem
                        required property var modelData
                        required property int index

                        readonly property bool isCenter: wallWin.selectedIndex === index
                        readonly property bool isCurrent: Services.currentWallpaper === modelData.path
                        readonly property int dist: index - wallWin.selectedIndex

                        width: 360
                        height: coverflowList.height

                        Rectangle {
                            id: cfCard
                            width: 340
                            height: 220
                            anchors.centerIn: parent
                            radius: 20
                            color: Theme.colSurfaceContainer
                            border.width: cfItem.isCurrent ? 3 : (cfItem.isCenter ? 2 : 1)
                            border.color: cfItem.isCurrent
                                ? Theme.colPrimary
                                : (cfItem.isCenter ? Theme.colSecondary : Theme.alpha(Theme.colOutlineVariant, 0.3))
                            clip: true
                            scale: cfItem.isCenter ? 1.06 : 0.84
                            opacity: cfItem.isCenter ? 1.0 : Math.max(0.45, 1.0 - Math.abs(cfItem.dist) * 0.22)

                            transform: Rotation {
                                origin.x: cfCard.width / 2
                                origin.y: cfCard.height / 2
                                axis { x: 0; y: 1; z: 0 }
                                angle: cfItem.dist === 0 ? 0 : (cfItem.dist < 0 ? 22 : -22)
                                Behavior on angle { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                            }

                            Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                            Behavior on opacity { NumberAnimation { duration: 220 } }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: "file://" + cfItem.modelData.path
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize.width: 520
                                sourceSize.height: 325
                                smooth: true
                            }

                            Rectangle {
                                visible: cfItem.isCurrent
                                anchors { top: parent.top; right: parent.right; margins: 10 }
                                implicitWidth: 26; implicitHeight: 26; radius: 13
                                color: Theme.colPrimary
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰄬"
                                    color: Theme.colOnPrimary
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 14
                                }
                            }

                            Rectangle {
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 32
                                color: Theme.alpha(Theme.colSurface, 0.80)
                                Text {
                                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                    text: cfItem.modelData.name
                                    color: Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (cfItem.isCenter) {
                                        Services.applyWallpaper(cfItem.modelData.path)
                                    } else {
                                        wallWin.selectedIndex = cfItem.index
                                    }
                                }
                            }
                        }
                    }
                }

                // Mouse wheel scrolls coverflow horizontally
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0 && wallWin.selectedIndex > 0) wallWin.selectedIndex--
                        else if (wheel.angleDelta.y < 0 && wallWin.selectedIndex < wallWin.filteredWallpapers.length - 1) wallWin.selectedIndex++
                    }
                }
            }

            // =================================================================
            // MODE 3: SKEWED DIAGONAL STRIP
            // =================================================================
            Item {
                visible: Services.wallpaperMode === "skew"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: skewList
                    anchors {
                        fill: parent
                        leftMargin: 32
                        rightMargin: 32
                    }
                    orientation: ListView.Horizontal
                    spacing: 10
                    highlightRangeMode: ListView.ApplyRange
                    preferredHighlightBegin: width * 0.25
                    preferredHighlightEnd: width * 0.75
                    highlightMoveDuration: 220
                    boundsBehavior: Flickable.StopAtBounds
                    model: wallWin.filteredWallpapers
                    currentIndex: wallWin.selectedIndex

                    delegate: Item {
                        id: skewItem
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: wallWin.selectedIndex === index
                        readonly property bool isCurrent: Services.currentWallpaper === modelData.path

                        width: isSelected ? 320 : 120
                        height: skewList.height - 16
                        anchors.verticalCenter: parent ? parent.verticalCenter : undefined

                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                        Rectangle {
                            id: skewCard
                            anchors.fill: parent
                            radius: 14
                            color: Theme.colSurfaceContainer
                            border.width: skewItem.isCurrent ? 3 : (skewItem.isSelected ? 2 : 1)
                            border.color: skewItem.isCurrent
                                ? Theme.colPrimary
                                : (skewItem.isSelected ? Theme.colSecondary : Theme.alpha(Theme.colOutlineVariant, 0.3))
                            clip: true

                            // Diagonal shear transform matching iNiR's Skew View
                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(
                                    1, -0.18, 0, 22,
                                    0, 1,     0, 0,
                                    0, 0,     1, 0,
                                    0, 0,     0, 1
                                )
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: "file://" + skewItem.modelData.path
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize.width: 480
                                sourceSize.height: 300
                                smooth: true
                            }

                            Rectangle {
                                visible: skewItem.isSelected
                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                height: 30
                                color: Theme.alpha(Theme.colSurface, 0.80)

                                Text {
                                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                    text: skewItem.modelData.name
                                    color: Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: wallWin.selectedIndex = skewItem.index
                                onClicked: {
                                    wallWin.selectedIndex = skewItem.index
                                    Services.applyWallpaper(skewItem.modelData.path)
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0 && wallWin.selectedIndex > 0) wallWin.selectedIndex--
                        else if (wheel.angleDelta.y < 0 && wallWin.selectedIndex < wallWin.filteredWallpapers.length - 1) wallWin.selectedIndex++
                    }
                }
            }

            // =================================================================
            // FOOTER HINT
            // =================================================================
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: `${wallWin.filteredWallpapers.length} wallpapers in ~/Pictures/Wallpaper`
                    color: Theme.colOnSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "Click or Enter to apply • Arrows / Scroll to browse • Esc to close"
                    color: Theme.colOnSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
