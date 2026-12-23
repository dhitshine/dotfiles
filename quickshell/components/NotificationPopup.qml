import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import ".."

Scope {
    id: root

    property var popups: [] // Array of { id, notification, appName, appIcon, image, summary, body, urgency, timeStr, actions, timeoutMs, hovered }
    property int _nextId: 1
    readonly property int maxVisible: 5
    readonly property int defaultTimeoutMs: 6000

    function _removeById(entryId, dismissRemote) {
        const idx = popups.findIndex(p => p.id === entryId)
        if (idx < 0) return
        const entry = popups[idx]
        if (dismissRemote && entry.notification) {
            try { entry.notification.dismiss() } catch (e) {}
        }
        const next = popups.slice()
        next.splice(idx, 1)
        popups = next
    }

    function _invokeAction(entryId, actionObj) {
        try { actionObj.invoke() } catch (e) {}
        _removeById(entryId, true)
    }

    NotificationServer {
        id: server
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true

            const entryId = root._nextId++
            const isCritical = notification.urgency === NotificationUrgency.Critical
            const rawTimeout = notification.expireTimeout
            const timeoutMs = isCritical ? 0 : (rawTimeout > 0 ? rawTimeout * 1000 : root.defaultTimeoutMs)

            const acts = []
            const rawActions = notification.actions ?? []
            for (let i = 0; i < rawActions.length; i++) {
                const a = rawActions[i]
                const label = (a.text && a.text.trim().length > 0)
                    ? a.text
                    : (a.identifier === "default" ? "Open" : a.identifier)
                acts.push({ action: a, text: label, identifier: a.identifier })
            }

            const entry = {
                id: entryId,
                notification: notification,
                appName: notification.appName || "Notification",
                appIcon: notification.appIcon || "",
                image: notification.image || "",
                summary: notification.summary || "",
                body: notification.body || "",
                critical: isCritical,
                timeStr: Qt.formatDateTime(new Date(), "HH:mm"),
                actions: acts,
                timeoutMs: timeoutMs
            }

            notification.closed.connect(() => {
                root._removeById(entryId, false)
            })

            const next = [entry].concat(root.popups)
            if (next.length > root.maxVisible) {
                next.length = root.maxVisible
            }
            root.popups = next
        }
    }

    PanelWindow {
        id: popupWindow
        visible: root.popups.length > 0
        anchors {
            top: true
            right: true
        }
        margins {
            top: 6
            right: Theme.barMarginHorizontal + 4
        }
        implicitWidth: 360
        implicitHeight: Math.max(1, notifColumn.implicitHeight)
        exclusiveZone: 0
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-notifications"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        ColumnLayout {
            id: notifColumn
            width: parent.width
            spacing: 8

            Repeater {
                model: root.popups

                delegate: Rectangle {
                    id: card
                    required property var modelData

                    property bool isHovered: cardMouse.containsMouse
                    property real remainingRatio: 1.0

                    Layout.fillWidth: true
                    implicitHeight: cardCol.implicitHeight + 24
                    radius: 18
                    color: modelData.critical
                        ? Theme.alpha(Theme.colErrorContainer, 0.97)
                        : Theme.alpha(Theme.colSurfaceContainerLow, 0.97)
                    border.width: 1
                    border.color: modelData.critical
                        ? Theme.alpha(Theme.colError, 0.55)
                        : Theme.alpha(Theme.colOutlineVariant, 0.38)
                    clip: true

                    // Entrance animation
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity {
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }

                    // Auto-dismiss timer (pauses on hover, disabled for critical)
                    Timer {
                        id: tickTimer
                        interval: 50
                        repeat: true
                        running: card.modelData.timeoutMs > 0 && !card.isHovered
                        onTriggered: {
                            card.remainingRatio -= (interval / card.modelData.timeoutMs)
                            if (card.remainingRatio <= 0) {
                                stop()
                                root._removeById(card.modelData.id, true)
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                root._removeById(card.modelData.id, true)
                                return
                            }
                            const defAction = card.modelData.actions.find(a => a.identifier === "default")
                            if (defAction) {
                                root._invokeAction(card.modelData.id, defAction.action)
                            } else {
                                root._removeById(card.modelData.id, true)
                            }
                        }
                    }

                    ColumnLayout {
                        id: cardCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 12
                        }
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // App icon / notification image badge
                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                implicitWidth: 38
                                implicitHeight: 38
                                radius: 12
                                color: card.modelData.critical
                                    ? Theme.alpha(Theme.colError, 0.25)
                                    : Theme.colPrimaryContainer
                                clip: true

                                Image {
                                    id: notifImage
                                    anchors.fill: parent
                                    visible: card.modelData.image.length > 0 && status === Image.Ready
                                    source: card.modelData.image
                                    fillMode: Image.PreserveAspectCrop
                                    smooth: true
                                }

                                IconImage {
                                    id: appIconImg
                                    anchors.centerIn: parent
                                    width: 22
                                    height: 22
                                    visible: !notifImage.visible && card.modelData.appIcon.length > 0 && source.toString().length > 0
                                    source: card.modelData.appIcon.length > 0 ? Quickshell.iconPath(card.modelData.appIcon, true) : ""
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: !notifImage.visible && !appIconImg.visible
                                    text: card.modelData.critical ? "󰀪" : "󰂚"
                                    color: card.modelData.critical ? Theme.colError : Theme.colPrimary
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: 18
                                    renderType: Text.NativeRendering
                                }
                            }

                            // App name, time, summary, body
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: card.modelData.appName
                                        color: card.modelData.critical
                                            ? Theme.alpha(Theme.colOnErrorContainer, 0.85)
                                            : Theme.colPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }

                                    Text {
                                        text: card.modelData.timeStr
                                        color: card.modelData.critical
                                            ? Theme.alpha(Theme.colOnErrorContainer, 0.7)
                                            : Theme.colOnSurfaceVariant
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        renderType: Text.NativeRendering
                                    }

                                    Rectangle {
                                        implicitWidth: 20
                                        implicitHeight: 20
                                        radius: 10
                                        color: closeBtnMouse.containsMouse
                                            ? Theme.alpha(Theme.colOnSurface, 0.14)
                                            : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            color: card.modelData.critical
                                                ? Theme.colOnErrorContainer
                                                : Theme.colOnSurfaceVariant
                                            font.family: Theme.monoFontFamily
                                            font.pixelSize: 11
                                            renderType: Text.NativeRendering
                                        }

                                        MouseArea {
                                            id: closeBtnMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root._removeById(card.modelData.id, true)
                                        }
                                    }
                                }

                                Text {
                                    visible: card.modelData.summary.length > 0
                                    Layout.fillWidth: true
                                    text: card.modelData.summary
                                    color: card.modelData.critical
                                        ? Theme.colOnErrorContainer
                                        : Theme.colOnSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    visible: card.modelData.body.length > 0
                                    Layout.fillWidth: true
                                    text: card.modelData.body
                                    color: card.modelData.critical
                                        ? Theme.alpha(Theme.colOnErrorContainer, 0.9)
                                        : Theme.colOnSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeNormal
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 4
                                    elide: Text.ElideRight
                                    textFormat: Text.StyledText
                                    renderType: Text.NativeRendering
                                }
                            }
                        }

                        // Action buttons (Material 3 tonal pills)
                        RowLayout {
                            visible: card.modelData.actions.length > 0
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: card.modelData.actions

                                delegate: Rectangle {
                                    id: actBtn
                                    required property var modelData

                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    radius: 14
                                    color: actMouse.containsMouse
                                        ? Theme.colPrimary
                                        : (card.modelData.critical
                                            ? Theme.alpha(Theme.colError, 0.28)
                                            : Theme.colSecondaryContainer)

                                    Behavior on color { ColorAnimation { duration: 130 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: actBtn.modelData.text
                                        color: actMouse.containsMouse
                                            ? Theme.colOnPrimary
                                            : (card.modelData.critical
                                                ? Theme.colOnErrorContainer
                                                : Theme.colOnSecondaryContainer)
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        renderType: Text.NativeRendering
                                    }

                                    MouseArea {
                                        id: actMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root._invokeAction(card.modelData.id, actBtn.modelData.action)
                                    }
                                }
                            }
                        }
                    }

                    // Subtle bottom timeout progress indicator (inset cleanly inside rounded corners)
                    Item {
                        visible: card.modelData.timeoutMs > 0
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            leftMargin: 14
                            rightMargin: 14
                            bottomMargin: 4
                        }
                        height: 2

                        Rectangle {
                            anchors.fill: parent
                            radius: 1
                            color: Theme.alpha(Theme.colOutlineVariant, 0.22)
                        }

                        Rectangle {
                            anchors {
                                left: parent.left
                                top: parent.top
                                bottom: parent.bottom
                            }
                            width: parent.width * Math.max(0, card.remainingRatio)
                            radius: 1
                            color: Theme.alpha(Theme.colPrimary, 0.8)
                        }
                    }
                }
            }
        }
    }
}
