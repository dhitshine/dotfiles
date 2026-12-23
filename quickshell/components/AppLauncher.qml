import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import ".."

PanelWindow {
    id: launcherWin

    visible: Services.launcherOpen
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
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: Services.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string query: ""
    property int selectedIndex: 0

    // Optional instant math evaluator when query looks like an expression
    readonly property string calcResult: {
        const q = query.trim()
        if (q.length < 2) return ""
        if (!/^[0-9+\-*/().%\s^]+$/.test(q)) return ""
        if (!/[+\-*/%^]/.test(q)) return ""
        try {
            const expr = q.replace(/\^/g, "**")
            const val = Function("\"use strict\"; return (" + expr + ")")()
            if (typeof val === "number" && isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(Math.round(val * 100000) / 100000)
            }
        } catch (e) {}
        return ""
    }

    readonly property bool isCommandMode: query.trim().startsWith(">")
    readonly property string commandText: isCommandMode ? query.trim().slice(1).trim() : ""

    readonly property var filteredApps: {
        if (isCommandMode) return []
        const all = Array.from(DesktopEntries.applications?.values ?? [])
            .filter(a => a && !a.noDisplay && a.name && a.name.trim().length > 0)
        const q = query.trim().toLowerCase()

        if (q.length === 0) {
            all.sort((a, b) => a.name.localeCompare(b.name))
            return all
        }

        const scored = []
        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            const name = (app.name || "").toLowerCase()
            const generic = (app.genericName || "").toLowerCase()
            const comment = (app.comment || "").toLowerCase()
            const id = (app.id || "").toLowerCase()

            let score = 0
            if (name === q) score = 1000
            else if (name.startsWith(q)) score = 500
            else if (name.includes(q)) score = 300
            else if (id.includes(q)) score = 200
            else if (generic.includes(q)) score = 120
            else if (comment.includes(q)) score = 60

            if (score > 0) {
                scored.push({ app: app, score: score })
            }
        }

        scored.sort((a, b) => {
            if (b.score !== a.score) return b.score - a.score
            return a.app.name.localeCompare(b.app.name)
        })
        return scored.map(x => x.app)
    }

    onVisibleChanged: {
        if (visible) {
            query = ""
            selectedIndex = 0
            focusTimer.restart()
        }
    }

    onQueryChanged: {
        selectedIndex = 0
    }

    Timer {
        id: focusTimer
        interval: 20
        onTriggered: searchInput.forceActiveFocus()
    }

    function launchSelected() {
        if (isCommandMode && commandText.length > 0) {
            const cmd = commandText
            Services.launcherOpen = false
            Services.run(cmd)
            return
        }
        if (calcResult.length > 0 && filteredApps.length === 0) {
            const res = calcResult
            Services.launcherOpen = false
            Services.run(`printf '%s' '${res}' | wl-copy && notify-send -a "Calculator" "Result copied" "${res}"`)
            return
        }
        const list = filteredApps
        if (list.length === 0) return
        const idx = Math.max(0, Math.min(list.length - 1, selectedIndex))
        const app = list[idx]
        Services.launcherOpen = false
        try {
            app.execute()
        } catch (e) {
            console.warn("AppLauncher: failed to execute", app?.name, e)
        }
    }

    // Backdrop scrim — click outside to close
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.colSurface, 0.45)

        MouseArea {
            anchors.fill: parent
            onClicked: Services.launcherOpen = false
        }
    }

    // Centered Material 3 Launcher Card
    Rectangle {
        id: card
        width: 580
        height: 500
        anchors.centerIn: parent
        radius: 26
        color: Theme.alpha(Theme.colSurfaceContainerLow, 0.97)
        border.width: 1
        border.color: Theme.alpha(Theme.colOutlineVariant, 0.42)
        clip: true

        scale: launcherWin.visible ? 1.0 : 0.96
        opacity: launcherWin.visible ? 1.0 : 0.0
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            onClicked: mouse => mouse.accepted = true
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 12

            // =================================================================
            // Material 3 Search Bar
            // =================================================================
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: 23
                color: Theme.colSurfaceContainer
                border.width: searchInput.activeFocus ? 1.5 : 1
                border.color: searchInput.activeFocus
                    ? Theme.colPrimary
                    : Theme.alpha(Theme.colOutlineVariant, 0.35)

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 16
                        rightMargin: 14
                    }
                    spacing: 10

                    Text {
                        text: launcherWin.isCommandMode ? "󰆍" : (launcherWin.calcResult.length > 0 ? "󰃬" : "")
                        color: Theme.colPrimary
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 16
                        renderType: Text.NativeRendering
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: Theme.colOnSurface
                        selectionColor: Theme.colPrimaryContainer
                        selectedTextColor: Theme.colOnPrimaryContainer
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                        clip: true
                        text: launcherWin.query
                        onTextChanged: launcherWin.query = text

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text.length === 0
                            text: "Search apps, calculate (2+2), or > command…"
                            color: Theme.colOnSurfaceVariant
                            font: searchInput.font
                        }

                        Keys.onEscapePressed: {
                            if (searchInput.text.length > 0) searchInput.text = ""
                            else Services.launcherOpen = false
                        }
                        Keys.onReturnPressed: launcherWin.launchSelected()
                        Keys.onEnterPressed: launcherWin.launchSelected()
                        Keys.onDownPressed: {
                            if (launcherWin.selectedIndex < launcherWin.filteredApps.length - 1) {
                                launcherWin.selectedIndex++
                                appList.ensureIndexVisible(launcherWin.selectedIndex)
                            }
                        }
                        Keys.onUpPressed: {
                            if (launcherWin.selectedIndex > 0) {
                                launcherWin.selectedIndex--
                                appList.ensureIndexVisible(launcherWin.selectedIndex)
                            }
                        }
                        Keys.onTabPressed: event => {
                            if (launcherWin.filteredApps.length > 0) {
                                launcherWin.selectedIndex = (launcherWin.selectedIndex + 1) % launcherWin.filteredApps.length
                                appList.ensureIndexVisible(launcherWin.selectedIndex)
                            }
                            event.accepted = true
                        }
                        Keys.onBacktabPressed: event => {
                            if (launcherWin.filteredApps.length > 0) {
                                launcherWin.selectedIndex = (launcherWin.selectedIndex - 1 + launcherWin.filteredApps.length) % launcherWin.filteredApps.length
                                appList.ensureIndexVisible(launcherWin.selectedIndex)
                            }
                            event.accepted = true
                        }
                    }

                    // Clear query button
                    Rectangle {
                        visible: searchInput.text.length > 0
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 12
                        color: clearMouse.containsMouse ? Theme.colSurfaceContainerHighest : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            color: Theme.colOnSurfaceVariant
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchInput.text = ""
                        }
                    }
                }
            }

            // =================================================================
            // Instant Calculator Result Card
            // =================================================================
            Rectangle {
                visible: launcherWin.calcResult.length > 0
                Layout.fillWidth: true
                implicitHeight: 54
                radius: 16
                color: Theme.colPrimaryContainer

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 14
                    }
                    spacing: 12

                    Text {
                        text: "󰃬"
                        color: Theme.colPrimary
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 20
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: `= ${launcherWin.calcResult}`
                            color: Theme.colOnPrimaryContainer
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "Click or press Enter to copy result"
                            color: Theme.alpha(Theme.colOnPrimaryContainer, 0.75)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const res = launcherWin.calcResult
                        Services.launcherOpen = false
                        Services.run(`printf '%s' '${res}' | wl-copy && notify-send -a "Calculator" "Result copied" "${res}"`)
                    }
                }
            }

            // =================================================================
            // Command Runner Card (`> command`)
            // =================================================================
            Rectangle {
                visible: launcherWin.isCommandMode
                Layout.fillWidth: true
                implicitHeight: 54
                radius: 16
                color: Theme.colSecondaryContainer

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 14
                    }
                    spacing: 12

                    Text {
                        text: "󰆍"
                        color: Theme.colPrimary
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 20
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: launcherWin.commandText.length > 0 ? launcherWin.commandText : "Type a shell command…"
                            color: Theme.colOnSecondaryContainer
                            font.family: Theme.monoFontFamily
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: "Press Enter to run"
                            color: Theme.alpha(Theme.colOnSecondaryContainer, 0.75)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcherWin.launchSelected()
                }
            }

            // =================================================================
            // Empty State
            // =================================================================
            Item {
                visible: !launcherWin.isCommandMode && launcherWin.calcResult.length === 0 && launcherWin.filteredApps.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰍉"
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.monoFontFamily
                        font.pixelSize: 28
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No matching applications"
                        color: Theme.colOnSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }
                }
            }

            // =================================================================
            // Scrollable Applications List (smooth glide highlight & wheel)
            // =================================================================
            Item {
                visible: launcherWin.filteredApps.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: appList
                    anchors.fill: parent
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    flickDeceleration: 2400
                    maximumFlickVelocity: 2800
                    model: launcherWin.filteredApps
                    currentIndex: launcherWin.selectedIndex

                    // Smooth gliding Material 3 selection pill (never auto-scrolls on hover)
                    highlightFollowsCurrentItem: true
                    highlightMoveDuration: 150
                    highlightMoveVelocity: -1
                    highlightRangeMode: ListView.NoHighlightRange

                    function ensureIndexVisible(idx) {
                        const maxY = Math.max(0, contentHeight - height)
                        if (maxY <= 0) return
                        const itemHeight = 52
                        const itemTop = idx * (itemHeight + spacing)
                        const itemBottom = itemTop + itemHeight
                        const viewTop = wheelScrollAnim.running ? targetY : contentY
                        const viewBottom = viewTop + height
                        let nextY = viewTop
                        if (itemTop < viewTop) nextY = itemTop
                        else if (itemBottom > viewBottom) nextY = itemBottom - height
                        else return
                        targetY = Math.max(0, Math.min(maxY, nextY))
                        wheelScrollAnim.to = targetY
                        wheelScrollAnim.restart()
                    }

                    highlight: Rectangle {
                        radius: 14
                        color: Theme.colPrimaryContainer
                        border.width: 1
                        border.color: Theme.alpha(Theme.colPrimary, 0.28)
                    }

                    // Smooth wheel scroll animation
                    property real targetY: 0
                    NumberAnimation {
                        id: wheelScrollAnim
                        target: appList
                        property: "contentY"
                        duration: 180
                        easing.type: Easing.OutCubic
                    }

                    onCountChanged: {
                        wheelScrollAnim.stop()
                        contentY = 0
                        targetY = 0
                    }

                    delegate: Item {
                        id: appRow
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: launcherWin.selectedIndex === index

                        width: appList.width
                        height: 52

                        Rectangle {
                            anchors.fill: parent
                            radius: 14
                            color: (!appRow.isSelected && rowMouse.containsMouse)
                                ? Theme.colSurfaceContainer
                                : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                launcherWin.selectedIndex = appRow.index
                                launcherWin.launchSelected()
                            }
                        }

                        RowLayout {
                            anchors {
                                fill: parent
                                leftMargin: 10
                                rightMargin: 12
                            }
                            spacing: 12

                            // App Icon
                            Rectangle {
                                implicitWidth: 36
                                implicitHeight: 36
                                radius: 10
                                color: appRow.isSelected
                                    ? Theme.alpha(Theme.colPrimary, 0.18)
                                    : Theme.colSurfaceContainerHigh
                                scale: appRow.isSelected ? 1.04 : 1.0
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 140 } }

                                IconImage {
                                    id: appIcon
                                    anchors.centerIn: parent
                                    width: 26
                                    height: 26
                                    visible: source.toString().length > 0
                                    source: appRow.modelData.icon ? Quickshell.iconPath(appRow.modelData.icon, true) : ""
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !appIcon.visible
                                    text: "󰣆"
                                    color: Theme.colPrimary
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 18
                                }
                            }

                            // Name & Comment/GenericName
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: appRow.modelData.name
                                    color: appRow.isSelected ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    font.weight: appRow.isSelected ? Font.DemiBold : Font.Medium
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }

                                Text {
                                    readonly property string sub: appRow.modelData.comment || appRow.modelData.genericName || ""
                                    visible: sub.length > 0
                                    Layout.fillWidth: true
                                    text: sub
                                    color: appRow.isSelected
                                        ? Theme.alpha(Theme.colOnPrimaryContainer, 0.78)
                                        : Theme.colOnSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                    Behavior on color { ColorAnimation { duration: 140 } }
                                }
                            }

                            // Enter hint pill on active selection
                            Rectangle {
                                opacity: appRow.isSelected ? 1.0 : 0.0
                                scale: appRow.isSelected ? 1.0 : 0.85
                                implicitWidth: 26
                                implicitHeight: 22
                                radius: 7
                                color: Theme.alpha(Theme.colPrimary, 0.25)
                                Behavior on opacity { NumberAnimation { duration: 130 } }
                                Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰌑"
                                    color: Theme.colOnPrimaryContainer
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }

                // Intercept wheel events for buttery smooth scrolling
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        const maxY = Math.max(0, appList.contentHeight - appList.height)
                        if (maxY <= 0) return
                        const base = wheelScrollAnim.running ? appList.targetY : appList.contentY
                        const delta = -wheel.angleDelta.y * 0.9
                        appList.targetY = Math.max(0, Math.min(maxY, base + delta))
                        wheelScrollAnim.to = appList.targetY
                        wheelScrollAnim.restart()
                    }
                }
            }

            // =================================================================
            // Footer
            // =================================================================
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: `${launcherWin.filteredApps.length} applications`
                    color: Theme.colOnSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "↑↓ Navigate • Enter Launch • Esc Close"
                    color: Theme.colOnSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
