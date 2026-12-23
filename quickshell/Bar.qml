import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "components"

PanelWindow {
    id: barWindow

    required property var modelData

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: Theme.barMarginTop
        left: Theme.barMarginHorizontal
        right: Theme.barMarginHorizontal
    }
    implicitHeight: Theme.barHeight
    exclusiveZone: 34
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"

    // Native Wayland idle inhibitor tied to this bar window
    IdleInhibitor {
        window: barWindow
        enabled: Services.idleInhibited
    }

    readonly property string activeWindowTitle: {
        const title = Hyprland.activeToplevel?.title ?? ""
        if (title.length === 0) return ""
        return title.length > 32 ? title.slice(0, 31) + "…" : title
    }

    readonly property var workspaceIds: {
        const idSet = new Set([1, 2, 3])
        const list = Hyprland.workspaces?.values ?? []
        for (let i = 0; i < list.length; i++) {
            const ws = list[i]
            if (ws && ws.id > 0) idSet.add(ws.id)
        }
        return Array.from(idSet).sort((a, b) => a - b)
    }

    function isWorkspaceOccupied(wsId) {
        const list = Hyprland.workspaces?.values ?? []
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === wsId) return true
        }
        return false
    }

    readonly property int focusedWorkspaceId: Hyprland.focusedWorkspace?.id ?? 1

    // Subtle M3 vertical separator inside an island
    component Divider: Rectangle {
        implicitWidth: 1
        implicitHeight: 14
        radius: 1
        color: Theme.alpha(Theme.colOutlineVariant, 0.45)
        Layout.leftMargin: 2
        Layout.rightMargin: 2
    }

    Item {
        anchors.fill: parent

        // =====================================================================
        // LEFT M3 ISLAND: Workspaces | Media + Cava | Utilities
        // =====================================================================
        PillGroup {
            id: leftIsland
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            containerColor: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
            horizontalPadding: 4
            innerSpacing: 4

            // Group 1: Hyprland Workspaces (inner tonal pill)
            PillGroup {
                pillHeight: Theme.chipHeight
                containerColor: Theme.colSurfaceContainer
                borderWidth: 0
                horizontalPadding: 3
                innerSpacing: 2

                MouseArea {
                    Layout.fillHeight: true
                    implicitWidth: wsRow.implicitWidth
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e-1' })")
                        else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'e+1' })")
                    }

                    RowLayout {
                        id: wsRow
                        anchors.centerIn: parent
                        spacing: 2

                        Repeater {
                            model: barWindow.workspaceIds

                            delegate: Rectangle {
                                id: wsBtn
                                required property int modelData
                                readonly property bool isFocused: barWindow.focusedWorkspaceId === modelData
                                readonly property bool isOccupied: barWindow.isWorkspaceOccupied(modelData)

                                implicitWidth: isFocused ? 26 : 20
                                implicitHeight: 20
                                radius: height / 2
                                color: {
                                    if (isFocused) return Theme.colPrimary
                                    if (wsMouse.containsMouse) return Theme.alpha(Theme.colPrimary, 0.25)
                                    if (isOccupied) return Theme.colPrimaryContainer
                                    return "transparent"
                                }

                                Behavior on implicitWidth {
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }
                                Behavior on color {
                                    ColorAnimation { duration: 160; easing.type: Easing.OutCubic }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(wsBtn.modelData)
                                    color: {
                                        if (wsBtn.isFocused) return Theme.colOnPrimary
                                        if (wsBtn.isOccupied) return Theme.colOnPrimaryContainer
                                        return Theme.colOnSurfaceVariant
                                    }
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: wsBtn.isFocused ? Font.Bold : Font.Medium
                                    renderType: Text.NativeRendering
                                }

                                MouseArea {
                                    id: wsMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsBtn.modelData + " })")
                                }
                            }
                        }
                    }
                }
            }

            // Group 9: Media (MPRIS + Prev/Pause/Next + Cava) — M3 secondaryContainer pill
            PillGroup {
                pillHeight: Theme.chipHeight
                containerColor: Theme.colSecondaryContainer
                borderWidth: 0
                horizontalPadding: 4
                innerSpacing: 1

                BarChip {
                    visible: Services.hasMedia
                    icon: Services.mediaPlayerIcon
                    text: Services.mediaDisplayText
                    iconColor: {
                        if (!Services.mediaPlaying) return Theme.colSecondary
                        if (Services.mediaIdentity.includes("spotify")) return Theme.colSuccess
                        if (Services.mediaIdentity.includes("firefox") || Services.mediaIdentity.includes("zen") || Services.mediaIdentity.includes("librewolf")) return Theme.colError
                        return Theme.colPrimary
                    }
                    textColor: Theme.colOnSecondaryContainer
                    hoverColor: Theme.alpha(Theme.colOnSecondaryContainer, 0.12)
                    maxTextWidth: 160
                    horizontalPadding: 6
                    tooltipText: Services.mediaTooltip
                    onClicked: Services.mediaPlayPause()
                }

                BarChip {
                    icon: "󰙣"
                    iconColor: Theme.colOnSecondaryContainer
                    hoverColor: Theme.alpha(Theme.colOnSecondaryContainer, 0.14)
                    horizontalPadding: 5
                    tooltipText: "Previous Track"
                    onClicked: Services.mediaPrevious()
                }

                BarChip {
                    icon: Services.mediaPlaying ? "" : ""
                    iconColor: Services.mediaPlaying ? Theme.colPrimary : Theme.colOnSecondaryContainer
                    hoverColor: Theme.alpha(Theme.colOnSecondaryContainer, 0.14)
                    horizontalPadding: 5
                    tooltipText: Services.mediaPlaying ? "Pause" : "Play"
                    onClicked: Services.mediaPlayPause()
                }

                BarChip {
                    icon: "󰙡"
                    iconColor: Theme.colOnSecondaryContainer
                    hoverColor: Theme.alpha(Theme.colOnSecondaryContainer, 0.14)
                    horizontalPadding: 5
                    tooltipText: "Next Track"
                    onClicked: Services.mediaNext()
                }

                BarChip {
                    visible: Services.cavaActive && Services.cavaBars.length > 0
                    text: Services.cavaBars
                    textColor: Theme.colPrimary
                    mono: true
                    clickable: false
                    horizontalPadding: 5
                    fontSize: 10
                }
            }

            Divider {}

            // Group 10: Display Mode, Idle Inhibitor, Power Profile, Pacman Updates
            BarChip {
                icon: "󰍺"
                iconColor: Theme.colOnSurface
                horizontalPadding: 6
                tooltipText: "Display mode (Windows+P)"
                onClicked: Services.run(Services.home + "/.config/waybar/Scripts/display-mode.sh")
            }

            BarChip {
                icon: Services.idleInhibited ? "󰅶" : "󰛊"
                iconColor: Services.idleInhibited ? Theme.colTertiary : Theme.colOnSurfaceVariant
                active: Services.idleInhibited
                activeColor: Theme.colTertiaryContainer
                activeTextColor: Theme.colOnTertiaryContainer
                horizontalPadding: 6
                tooltipText: Services.idleInhibited ? "Idle inhibitor: Active (Click to disable)" : "Idle inhibitor: Inactive (Click to keep awake)"
                onClicked: Services.toggleIdleInhibitor()
            }

            BarChip {
                text: Services.powerProfileText
                textColor: {
                    if (Services.powerProfileClass === "performance") return Theme.colTertiary
                    if (Services.powerProfileClass === "power-saver") return Theme.colSuccess
                    return Theme.colOnSurface
                }
                horizontalPadding: 7
                tooltipText: Services.powerProfileTooltip
                onClicked: Services.cyclePowerProfile()
            }

            BarChip {
                icon: "󰮯"
                text: String(Services.pacmanUpdates)
                iconColor: Services.pacmanUpdates > 0 ? Theme.colPrimary : Theme.colOnSurfaceVariant
                textColor: Services.pacmanUpdates > 0 ? Theme.colOnSurface : Theme.colOnSurfaceVariant
                horizontalPadding: 6
                tooltipText: Services.pacmanUpdates > 0
                    ? `${Services.pacmanUpdates} Pacman updates available\nClick to update system`
                    : "System is up to date\nClick to run pacman -Syu"
                onClicked: Services.run("kitty -e zsh -c 'sudo pacman -Syu; exec zsh'")
            }
        }

        // =====================================================================
        // CENTER M3 ISLAND: Active Window (Group 5)
        // =====================================================================
        PillGroup {
            id: centerIsland
            anchors.centerIn: parent
            visible: barWindow.activeWindowTitle.length > 0
            containerColor: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
            horizontalPadding: 10

            BarChip {
                icon: "󰶞"
                text: barWindow.activeWindowTitle
                iconColor: Theme.colPrimary
                textColor: Theme.colOnSurface
                clickable: false
                horizontalPadding: 2
                maxTextWidth: 260
            }
        }

        // =====================================================================
        // RIGHT M3 ISLAND: Connectivity & Actions | Clock/Vol/Backlight | Resources
        // =====================================================================
        PillGroup {
            id: rightIsland
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            containerColor: Theme.alpha(Theme.colSurfaceContainerLow, 0.94)
            horizontalPadding: 4
            innerSpacing: 3

            // Group 4: Bluetooth, Network, Battery, Power, Wallpaper
            BarChip {
                text: Services.btLabel
                textColor: (Services.btConnectedCount > 0 || Services.btMenuOpen) ? Theme.colPrimary : (Services.btEnabled ? Theme.colOnSurface : Theme.colOnSurfaceVariant)
                active: Services.btMenuOpen
                activeColor: Theme.colPrimaryContainer
                activeTextColor: Theme.colOnPrimaryContainer
                mono: true
                horizontalPadding: 6
                tooltipText: Services.btMenuOpen ? "" : Services.btTooltip
                onClicked: Services.toggleBtMenu()
            }

            BarChip {
                icon: Services.netIcon
                text: Services.netType === "ethernet" ? Services.netIp.split("/")[0] : ""
                iconColor: Services.netType === "disconnected" ? Theme.colError : (Services.wifiMenuOpen ? Theme.colPrimary : Theme.colOnSurface)
                textColor: Theme.colOnSurface
                active: Services.wifiMenuOpen
                activeColor: Theme.colPrimaryContainer
                activeTextColor: Theme.colOnPrimaryContainer
                horizontalPadding: 6
                tooltipText: Services.wifiMenuOpen ? "" : Services.netTooltip
                onClicked: Services.toggleWifiMenu()
            }

            BarChip {
                visible: Services.batteryAvailable
                icon: Services.batteryIcon
                text: `${Services.batteryPercent}%`
                iconColor: {
                    if (Services.batteryCritical) return Theme.colError
                    if (Services.batteryWarning) return Theme.colTertiary
                    if (Services.batteryCharging) return Theme.colSuccess
                    return Theme.colOnSurface
                }
                textColor: {
                    if (Services.batteryCritical) return Theme.colError
                    if (Services.batteryWarning) return Theme.colTertiary
                    return Theme.colOnSurface
                }
                clickable: false
                horizontalPadding: 6
                tooltipText: Services.batteryTooltip
            }

            BarChip {
                icon: ""
                iconColor: (hovered || Services.sessionMenuOpen) ? Theme.colError : Theme.colOnSurface
                hoverColor: Theme.alpha(Theme.colError, 0.18)
                active: Services.sessionMenuOpen
                activeColor: Theme.colErrorContainer
                activeTextColor: Theme.colOnErrorContainer
                horizontalPadding: 6
                tooltipText: Services.sessionMenuOpen ? "" : "Power Menu (Super+W)"
                onClicked: Services.toggleSessionMenu()
            }

            BarChip {
                icon: ""
                iconColor: Services.wallpaperMenuOpen ? Theme.colPrimary : Theme.colOnSurface
                active: Services.wallpaperMenuOpen
                activeColor: Theme.colPrimaryContainer
                activeTextColor: Theme.colOnPrimaryContainer
                horizontalPadding: 6
                tooltipText: Services.wallpaperMenuOpen ? "" : "Wallpaper Selector"
                onClicked: Services.toggleWallpaperMenu()
            }

            // Group 3: Clock, WirePlumber, Backlight (iNiR M3 primaryContainer accent pill)
            PillGroup {
                pillHeight: Theme.chipHeight
                containerColor: Theme.colPrimaryContainer
                borderWidth: 0
                horizontalPadding: 5
                innerSpacing: 2

                BarChip {
                    icon: "󰢚"
                    text: Services.showDateAlt ? Services.dateText : Services.timeText
                    iconColor: Theme.colPrimary
                    textColor: Theme.colOnPrimaryContainer
                    hoverColor: Theme.alpha(Theme.colOnPrimaryContainer, 0.12)
                    horizontalPadding: 6
                    tooltipText: Services.fullDateTooltip + "\nClick to toggle date"
                    onClicked: Services.showDateAlt = !Services.showDateAlt
                }

                BarChip {
                    icon: Services.volumeIcon
                    text: `${Services.volumePercent}%`
                    iconColor: Services.audioMuted ? Theme.colError : Theme.colOnPrimaryContainer
                    textColor: Services.audioMuted ? Theme.colError : Theme.colOnPrimaryContainer
                    hoverColor: Theme.alpha(Theme.colOnPrimaryContainer, 0.12)
                    active: Services.audioMenuOpen
                    activeColor: Theme.alpha(Theme.colPrimary, 0.30)
                    activeTextColor: Theme.colOnPrimaryContainer
                    horizontalPadding: 6
                    tooltipText: Services.audioMenuOpen ? "" : `Volume: ${Services.volumePercent}%${Services.audioMuted ? " (Muted)" : ""}\nLeft-click: Audio Mixer • Right-click: Mute • Scroll: Adjust`
                    onClicked: Services.toggleAudioMenu()
                    onRightClicked: Services.toggleMute()
                    onWheelUp: Services.adjustVolume(5)
                    onWheelDown: Services.adjustVolume(-5)
                }

                BarChip {
                    icon: Services.backlightIcon
                    text: `${Services.brightnessPercent}%`
                    iconColor: Theme.colOnPrimaryContainer
                    textColor: Theme.colOnPrimaryContainer
                    hoverColor: Theme.alpha(Theme.colOnPrimaryContainer, 0.12)
                    horizontalPadding: 6
                    tooltipText: `Brightness: ${Services.brightnessPercent}%\nScroll to adjust`
                    onWheelUp: Services.adjustBrightness(5)
                    onWheelDown: Services.adjustBrightness(-5)
                }
            }

            // Group 2: System Resources (CPU, Temperature, Disk, Memory)
            PillGroup {
                pillHeight: Theme.chipHeight
                containerColor: Services.tempC >= 80 ? Theme.colErrorContainer : Theme.colSurfaceContainer
                borderWidth: 0
                horizontalPadding: 5
                innerSpacing: 1

                BarChip {
                    icon: ""
                    text: `${Services.cpuUsage}%`
                    iconColor: Services.cpuUsage >= 85 ? Theme.colError : Theme.colTertiary
                    textColor: Theme.colOnSurface
                    horizontalPadding: 5
                    tooltipText: `CPU Usage: ${Services.cpuUsage}%\nClick to open btop`
                    onClicked: Services.run("kitty -e zsh -c 'btop; exec zsh'")
                }

                BarChip {
                    icon: ""
                    text: `${Services.tempC}°C`
                    iconColor: Services.tempC >= 80 ? Theme.colError : Theme.colTertiary
                    textColor: Services.tempC >= 80 ? Theme.colError : Theme.colOnSurface
                    horizontalPadding: 5
                    tooltipText: `CPU Temperature: ${Services.tempC}°C\nClick to open btop`
                    onClicked: Services.run("kitty -e zsh -c 'btop; exec zsh'")
                }

                BarChip {
                    icon: "󰋊"
                    text: `${Services.diskUsage}%`
                    iconColor: Theme.colSecondary
                    textColor: Theme.colOnSurface
                    clickable: false
                    horizontalPadding: 5
                    tooltipText: `Disk (/) Usage: ${Services.diskUsage}%`
                }

                BarChip {
                    icon: ""
                    text: `${Services.memUsage}%`
                    iconColor: Services.memUsage >= 85 ? Theme.colError : Theme.colSecondary
                    textColor: Theme.colOnSurface
                    clickable: false
                    horizontalPadding: 5
                    tooltipText: `Memory Usage: ${Services.memUsage}%`
                }
            }
        }
    }
}
