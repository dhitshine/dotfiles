pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")

    // =========================================================================
    // Helper: run detached command
    // =========================================================================
    function run(cmd) {
        Quickshell.execDetached(["bash", "-c", cmd])
    }

    // =========================================================================
    // Idle Inhibitor state (bound to IdleInhibitor in shell.qml)
    // =========================================================================
    property bool idleInhibited: false

    function toggleIdleInhibitor() {
        idleInhibited = !idleInhibited
    }

    // =========================================================================
    // Clock
    // =========================================================================
    property string timeText: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateText: Qt.formatDateTime(new Date(), "yyyy-MM-dd")
    property string fullDateTooltip: Qt.formatDateTime(new Date(), "dddd, dd MMMM yyyy")
    property bool showDateAlt: false

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const now = new Date()
            root.timeText = Qt.formatDateTime(now, "HH:mm")
            root.dateText = Qt.formatDateTime(now, "yyyy-MM-dd")
            root.fullDateTooltip = Qt.formatDateTime(now, "dddd, dd MMMM yyyy")
        }
    }

    // =========================================================================
    // Audio (PipeWire / WirePlumber — Output, Input, Per-App Streams)
    // =========================================================================
    property bool audioMenuOpen: false
    property bool _osdReady: false

    Timer {
        id: osdReadyTimer
        interval: 1500
        running: true
        repeat: false
        onTriggered: root._osdReady = true
    }

    function toggleAudioMenu() {
        audioMenuOpen = !audioMenuOpen
    }

    readonly property PwNode audioSink: Pipewire.defaultAudioSink
    readonly property PwNode audioSource: Pipewire.defaultAudioSource

    readonly property var audioSinks: {
        const list = Pipewire.nodes?.values ?? []
        return list.filter(n => n && n.isSink && !n.isStream && n.audio)
    }

    readonly property var audioSources: {
        const list = Pipewire.nodes?.values ?? []
        return list.filter(n => n && !n.isSink && !n.isStream && n.audio && !String(n.name ?? "").includes(".monitor"))
    }

    readonly property var audioAppStreams: {
        const list = Pipewire.nodes?.values ?? []
        return list.filter(n => n && n.isSink && n.isStream && n.audio)
    }

    PwObjectTracker {
        objects: {
            const arr = []
            if (Pipewire.defaultAudioSink) arr.push(Pipewire.defaultAudioSink)
            if (Pipewire.defaultAudioSource) arr.push(Pipewire.defaultAudioSource)
            for (const n of root.audioSinks) arr.push(n)
            for (const n of root.audioSources) arr.push(n)
            for (const n of root.audioAppStreams) arr.push(n)
            return arr
        }
    }

    readonly property int volumePercent: {
        const vol = audioSink?.audio?.volume
        return (vol !== undefined && !isNaN(vol)) ? Math.round(vol * 100) : 0
    }
    readonly property bool audioMuted: audioSink?.audio?.muted ?? false

    readonly property int micVolumePercent: {
        const vol = audioSource?.audio?.volume
        return (vol !== undefined && !isNaN(vol)) ? Math.round(vol * 100) : 0
    }
    readonly property bool micMuted: audioSource?.audio?.muted ?? false

    readonly property string volumeIcon: {
        if (audioMuted || volumePercent === 0) return "󰖁"
        if (volumePercent < 34) return ""
        if (volumePercent < 67) return ""
        return ""
    }

    function nodeFriendlyName(node) {
        if (!node) return "Unknown"
        const appName = node.properties?.["application.name"]
        if (node.isStream && appName) return appName
        return node.nickname || node.description || node.name || "Unknown"
    }

    function setDefaultSink(node) {
        if (node) Pipewire.preferredDefaultAudioSink = node
    }

    function setDefaultSource(node) {
        if (node) Pipewire.preferredDefaultAudioSource = node
    }

    function setNodeVolume(node, fraction) {
        if (!node || !node.audio) return
        node.audio.volume = Math.max(0, Math.min(1.5, fraction))
    }

    function toggleNodeMute(node) {
        if (!node || !node.audio) return
        node.audio.muted = !node.audio.muted
    }

    function adjustVolume(deltaPercent) {
        const sign = deltaPercent >= 0 ? "+" : "-"
        const amount = Math.abs(deltaPercent)
        run(`wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ ${amount}%${sign}`)
    }

    function toggleMute() {
        run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
    }

    // =========================================================================
    // On-Screen Display (OSD) for Volume & Brightness
    // =========================================================================
    property bool osdVisible: false
    property string osdType: "volume" // "volume" | "brightness"
    property int osdValue: 0
    property bool osdMuted: false
    property string osdIcon: ""
    property string osdLabel: "Volume"

    Timer {
        id: osdHideTimer
        interval: 1800
        repeat: false
        onTriggered: root.osdVisible = false
    }

    function showVolumeOsd() {
        if (!_osdReady || audioMenuOpen) return
        osdType = "volume"
        osdValue = volumePercent
        osdMuted = audioMuted
        osdIcon = volumeIcon
        osdLabel = audioMuted ? "Muted" : "Volume"
        osdVisible = true
        osdHideTimer.restart()
    }

    function showBrightnessOsd() {
        if (!_osdReady) return
        osdType = "brightness"
        osdValue = brightnessPercent
        osdMuted = false
        osdIcon = backlightIcon
        osdLabel = "Brightness"
        osdVisible = true
        osdHideTimer.restart()
    }

    function showMicOsd() {
        if (!_osdReady || audioMenuOpen) return
        osdType = "mic"
        osdValue = micMuted ? 0 : micVolumePercent
        osdMuted = micMuted
        osdIcon = micMuted ? "󰍭" : "󰍬"
        osdLabel = micMuted ? "Mic Muted" : "Mic Active"
        osdVisible = true
        osdHideTimer.restart()
    }

    onVolumePercentChanged: showVolumeOsd()
    onAudioMutedChanged: showVolumeOsd()
    onMicMutedChanged: showMicOsd()
    onBrightnessPercentChanged: showBrightnessOsd()

    // =========================================================================
    // Backlight (brightnessctl)
    // =========================================================================
    property int brightnessPercent: 50
    readonly property var _backlightIcons: ["", "", "", "", "", "", "", "", ""]
    readonly property string backlightIcon: {
        const idx = Math.min(_backlightIcons.length - 1, Math.max(0, Math.floor((brightnessPercent / 100) * (_backlightIcons.length - 1))))
        return _backlightIcons[idx]
    }

    Process {
        id: backlightProc
        command: ["brightnessctl", "-m"]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split(",")
                if (parts.length >= 4) {
                    const pct = parseInt(parts[3].replace("%", ""))
                    if (!isNaN(pct)) root.brightnessPercent = pct
                }
            }
        }
    }

    Timer {
        interval: 450
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!backlightProc.running) backlightProc.running = true
        }
    }

    function adjustBrightness(deltaPercent) {
        const arg = deltaPercent >= 0 ? `${deltaPercent}%+` : `${Math.abs(deltaPercent)}%-`
        run(`brightnessctl -e4 -n2 set ${arg}`)
        root.brightnessPercent = Math.max(1, Math.min(100, root.brightnessPercent + deltaPercent))
        backlightRefreshDelay.restart()
    }

    Timer {
        id: backlightRefreshDelay
        interval: 150
        onTriggered: {
            if (!backlightProc.running) backlightProc.running = true
        }
    }

    // =========================================================================
    // Battery (UPower)
    // =========================================================================
    readonly property bool batteryAvailable: UPower.displayDevice?.isLaptopBattery ?? false
    readonly property int batteryPercent: Math.round((UPower.displayDevice?.percentage ?? 1) * 100)
    readonly property bool batteryCharging: UPower.displayDevice?.state === UPowerDeviceState.Charging
    readonly property bool batteryFull: UPower.displayDevice?.state === UPowerDeviceState.FullyCharged
    readonly property bool batteryWarning: !batteryCharging && batteryPercent <= 30 && batteryPercent > 15
    readonly property bool batteryCritical: !batteryCharging && batteryPercent <= 15

    readonly property string batteryIcon: {
        if (batteryCharging) return "󰂄"
        if (batteryPercent >= 85) return ""
        if (batteryPercent >= 60) return ""
        if (batteryPercent >= 35) return ""
        if (batteryPercent >= 15) return ""
        return ""
    }

    readonly property string batteryTooltip: {
        const dev = UPower.displayDevice
        if (!dev || !dev.isLaptopBattery) return "No battery"
        const sec = batteryCharging ? dev.timeToFull : dev.timeToEmpty
        let timeStr = ""
        if (sec > 0) {
            const hrs = Math.floor(sec / 3600)
            const mins = Math.floor((sec % 3600) / 60)
            timeStr = batteryCharging
                ? ` • ${hrs}h ${mins}m until full`
                : ` • ${hrs}h ${mins}m left`
        }
        const status = batteryCharging ? "Charging" : (batteryFull ? "Full" : "Discharging")
        return `${batteryPercent}% (${status})${timeStr}`
    }

    // =========================================================================
    // Bluetooth (Quickshell.Bluetooth)
    // =========================================================================
    property bool btMenuOpen: false

    function toggleBtMenu() {
        btMenuOpen = !btMenuOpen
        const adapter = Bluetooth.defaultAdapter
        if (adapter && !btMenuOpen && adapter.discovering) {
            adapter.discovering = false
        }
    }

    function btTogglePower() {
        const adapter = Bluetooth.defaultAdapter
        if (!adapter) return
        adapter.enabled = !adapter.enabled
    }

    function btToggleScan() {
        const adapter = Bluetooth.defaultAdapter
        if (!adapter || !adapter.enabled) return
        adapter.discovering = !adapter.discovering
    }

    function btIconForDevice(iconName) {
        const ic = String(iconName ?? "").toLowerCase()
        if (ic.includes("headset") || ic.includes("headphone")) return "󰋋"
        if (ic.includes("audio") || ic.includes("speaker")) return "󰓃"
        if (ic.includes("keyboard")) return "󰌌"
        if (ic.includes("mouse")) return "󰍽"
        if (ic.includes("phone")) return "󰏲"
        if (ic.includes("gaming") || ic.includes("joystick")) return "󰊗"
        if (ic.includes("computer") || ic.includes("laptop")) return "󰌢"
        return "󰂯"
    }

    readonly property bool btEnabled: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property bool btDiscovering: Bluetooth.defaultAdapter?.discovering ?? false
    readonly property var btDevices: {
        const adapter = Bluetooth.defaultAdapter
        if (!adapter || !adapter.devices) return []
        const list = adapter.devices.values.filter(d => d && (d.connected || d.paired || (d.name && d.name.trim().length > 0)))
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            if (a.paired !== b.paired) return a.paired ? -1 : 1
            return String(a.name || a.address).localeCompare(String(b.name || b.address))
        })
        return list
    }
    readonly property var btConnectedDevices: {
        const adapter = Bluetooth.defaultAdapter
        if (!adapter || !adapter.devices) return []
        return adapter.devices.values.filter(d => d.connected)
    }
    readonly property int btConnectedCount: btConnectedDevices.length
    readonly property string btLabel: {
        if (!btEnabled) return "󰂲"
        if (btConnectedCount === 0) return "󰂯"
        const first = btConnectedDevices[0]
        if (first && first.batteryAvailable) {
            return `󰂯 ${Math.round(first.battery * 100)}%`
        }
        return `󰂯 ${btConnectedCount}`
    }
    readonly property string btTooltip: {
        if (!btEnabled) return "Bluetooth is off\nClick to manage Bluetooth"
        if (btConnectedCount === 0) return "Bluetooth is on (no devices)\nClick to manage Bluetooth"
        const lines = btConnectedDevices.map(d => {
            const bat = d.batteryAvailable ? ` (${Math.round(d.battery * 100)}%)` : ""
            return `${d.name || "Device"}${bat}`
        })
        return lines.join("\n")
    }

    // =========================================================================
    // Network & Wi-Fi Manager (nmcli)
    // =========================================================================
    property string netType: "disconnected" // wifi | ethernet | disconnected
    property string netSsid: ""
    property string netIp: ""
    property int netSignal: 0
    property string netIfname: ""

    property bool wifiMenuOpen: false
    property bool wifiEnabled: true
    property bool wifiScanning: false
    property string wifiBusySsid: ""
    property string wifiError: ""
    property var wifiNetworks: []

    readonly property var _wifiIcons: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    function wifiIconForSignal(sig) {
        const idx = Math.min(4, Math.max(0, Math.floor((sig / 100) * 4)))
        return _wifiIcons[idx]
    }
    readonly property string netIcon: {
        if (netType === "ethernet") return "󰌗"
        if (netType === "wifi") return wifiIconForSignal(netSignal)
        return "󰖪"
    }
    readonly property string netTooltip: {
        if (netType === "wifi") return `${netSsid || "Wi-Fi"} (${netSignal}%)\n${netIfname}${netIp ? " • " + netIp : ""}\nClick to manage Wi-Fi`
        if (netType === "ethernet") return `Ethernet (${netIfname})\n${netIp || "Connected"}\nClick to manage Wi-Fi`
        return "Disconnected\nClick to open Wi-Fi menu"
    }

    function toggleWifiMenu() {
        wifiMenuOpen = !wifiMenuOpen
        if (wifiMenuOpen) {
            wifiError = ""
            scanWifi(true)
        }
    }

    function scanWifi(rescan) {
        if (wifiScanProc.running) return
        wifiScanning = true
        wifiScanProc.rescanFlag = rescan ? "yes" : "no"
        wifiScanProc.running = true
    }

    function toggleWifiRadio() {
        const next = wifiEnabled ? "off" : "on"
        wifiError = ""
        wifiRadioProc.command = ["nmcli", "radio", "wifi", next]
        wifiRadioProc.running = true
    }

    function connectWifi(ssid, password) {
        if (!ssid || wifiActionProc.running) return
        wifiBusySsid = ssid
        wifiError = ""
        if (password && password.length > 0) {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password]
        } else {
            wifiActionProc.command = ["nmcli", "dev", "wifi", "connect", ssid]
        }
        wifiActionProc.running = true
    }

    function disconnectWifi(ssid) {
        if (!ssid || wifiActionProc.running) return
        wifiBusySsid = ssid
        wifiError = ""
        wifiActionProc.command = ["nmcli", "connection", "down", ssid]
        wifiActionProc.running = true
    }

    function forgetWifi(ssid) {
        if (!ssid || wifiActionProc.running) return
        wifiBusySsid = ssid
        wifiError = ""
        wifiActionProc.command = ["nmcli", "connection", "delete", ssid]
        wifiActionProc.running = true
    }

    Process {
        id: wifiRadioProc
        onExited: {
            if (!netProc.running) netProc.running = true
            scanWifi(true)
        }
    }

    Process {
        id: wifiActionProc
        property string _errBuf: ""
        stderr: SplitParser {
            onRead: data => {
                wifiActionProc._errBuf += data.trim() + " "
            }
        }
        onStarted: _errBuf = ""
        onExited: code => {
            root.wifiBusySsid = ""
            if (code !== 0) {
                root.wifiError = _errBuf.trim() || "Failed to update Wi-Fi connection"
            } else {
                root.wifiError = ""
            }
            if (!netProc.running) netProc.running = true
            scanWifi(false)
        }
    }

    Process {
        id: wifiScanProc
        property string rescanFlag: "yes"
        property var _lines: []
        command: [
            "bash", "-c",
            "radio=$(nmcli -t -f WIFI general 2>/dev/null | head -n1); " +
            "echo \"RADIO|${radio}\"; " +
            "if [ \"$radio\" != \"enabled\" ]; then exit 0; fi; " +
            "nmcli -t -f NAME,TYPE connection show 2>/dev/null | awk -F: '$2==\"802-11-wireless\" {print \"SAVED|\"$1}'; " +
            "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan " + rescanFlag + " 2>/dev/null | sed 's/^/AP|/'"
        ]
        onStarted: _lines = []
        stdout: SplitParser {
            onRead: data => {
                wifiScanProc._lines.push(data)
            }
        }
        onExited: {
            const savedSet = new Set()
            const bySsid = {}
            let radioEnabled = root.wifiEnabled

            for (let i = 0; i < _lines.length; i++) {
                const line = _lines[i]
                if (line.startsWith("RADIO|")) {
                    radioEnabled = line.slice(6).trim() === "enabled"
                } else if (line.startsWith("SAVED|")) {
                    const name = line.slice(6).trim()
                    if (name.length > 0) savedSet.add(name)
                } else if (line.startsWith("AP|")) {
                    // Format: AP|<in-use>:<signal>:<security>:<ssid (may contain colons)>
                    const rest = line.slice(3)
                    const p1 = rest.indexOf(":")
                    if (p1 < 0) continue
                    const p2 = rest.indexOf(":", p1 + 1)
                    if (p2 < 0) continue
                    const p3 = rest.indexOf(":", p2 + 1)
                    if (p3 < 0) continue

                    const inUse = rest.slice(0, p1).trim() === "*"
                    const signal = parseInt(rest.slice(p1 + 1, p2)) || 0
                    const security = rest.slice(p2 + 1, p3).trim()
                    const ssid = rest.slice(p3 + 1).replace(/\\:/g, ":").trim()
                    if (!ssid) continue

                    const existing = bySsid[ssid]
                    if (!existing || inUse || (!existing.active && signal > existing.signal)) {
                        bySsid[ssid] = {
                            ssid: ssid,
                            signal: signal,
                            security: security,
                            secured: security.length > 0 && security !== "--",
                            active: inUse,
                            saved: savedSet.has(ssid)
                        }
                    }
                }
            }

            root.wifiEnabled = radioEnabled
            const list = Object.values(bySsid)
            list.sort((a, b) => {
                if (a.active !== b.active) return a.active ? -1 : 1
                if (a.saved !== b.saved) return a.saved ? -1 : 1
                return b.signal - a.signal
            })
            root.wifiNetworks = radioEnabled ? list : []
            root.wifiScanning = false
        }
    }

    Process {
        id: netProc
        command: [
            "bash", "-c",
            "radio=$(nmcli -t -f WIFI general 2>/dev/null | head -n1); " +
            "active=$(nmcli -t -f TYPE,STATE,DEVICE,CONNECTION dev status 2>/dev/null | awk -F: '$2==\"connected\" {print; exit}'); " +
            "if [ -z \"$active\" ]; then echo \"disconnected|||||${radio}\"; exit 0; fi; " +
            "type=$(echo \"$active\" | cut -d: -f1); dev=$(echo \"$active\" | cut -d: -f3); conn=$(echo \"$active\" | cut -d: -f4); " +
            "ip=$(ip -4 -o addr show dev \"$dev\" 2>/dev/null | awk '{print $4}' | head -n1); " +
            "sig=0; if [ \"$type\" = \"wifi\" ]; then sig=$(nmcli -t -f IN-USE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"*\" {print $2; exit}'); fi; " +
            "echo \"${type}|${conn}|${ip}|${sig:-0}|${dev}|${radio}\""
        ]
        stdout: SplitParser {
            onRead: data => {
                const p = data.trim().split("|")
                if (p.length >= 6) {
                    root.netType = p[0] || "disconnected"
                    root.netSsid = p[1] || ""
                    root.netIp = p[2] || ""
                    root.netSignal = parseInt(p[3]) || 0
                    root.netIfname = p[4] || ""
                    root.wifiEnabled = (p[5] || "enabled") === "enabled"
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!netProc.running) netProc.running = true
        }
    }

    // =========================================================================
    // MPRIS Media Player
    // =========================================================================
    readonly property var activePlayer: {
        const list = Mpris.players?.values ?? []
        if (list.length === 0) return null
        const playing = list.find(p => p.playbackState === MprisPlaybackState.Playing)
        return playing ?? list[0]
    }
    readonly property bool hasMedia: activePlayer !== null
    readonly property bool mediaPlaying: activePlayer?.playbackState === MprisPlaybackState.Playing
    readonly property string mediaTitle: activePlayer?.trackTitle ?? ""
    readonly property string mediaArtist: activePlayer?.trackArtist ?? ""
    readonly property string mediaIdentity: (activePlayer?.identity ?? activePlayer?.desktopEntry ?? "").toLowerCase()

    readonly property string mediaPlayerIcon: {
        if (!mediaPlaying) return "󰏤"
        if (mediaIdentity.includes("spotify")) return "󰓇"
        if (mediaIdentity.includes("firefox") || mediaIdentity.includes("zen") || mediaIdentity.includes("librewolf")) return "󰗃"
        return "󰝚"
    }

    readonly property string mediaDisplayText: {
        if (!hasMedia) return ""
        const t = mediaTitle.trim()
        const a = mediaArtist.trim()
        const combined = (t && a) ? `${t} - ${a}` : (t || a || activePlayer?.identity || "Media")
        return combined.length > 22 ? combined.slice(0, 21) + "…" : combined
    }

    readonly property string mediaTooltip: {
        if (!hasMedia) return "No media playing"
        const status = mediaPlaying ? "Playing" : "Paused"
        const info = (mediaTitle && mediaArtist) ? `${mediaTitle} - ${mediaArtist}` : (mediaTitle || mediaArtist || "Media")
        return `${status}: ${info}`
    }

    function mediaPlayPause() {
        if (activePlayer) activePlayer.togglePlaying()
        else run("playerctl play-pause")
    }
    function mediaNext() {
        if (activePlayer) activePlayer.next()
        else run("playerctl next")
    }
    function mediaPrevious() {
        if (activePlayer) activePlayer.previous()
        else run("playerctl previous")
    }

    // =========================================================================
    // Cava Audio Visualizer (15 bars, streaming raw ASCII)
    // =========================================================================
    property string cavaBars: ""
    property bool cavaActive: false
    readonly property var _cavaGlyphs: ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]

    Process {
        id: cavaProc
        running: true
        command: [
            "bash", "-c",
            "cfg=/tmp/qs-cava.conf; printf '[general]\\nframerate = 30\\nbars = 12\\nautosens = 1\\n[input]\\nmethod = pulse\\nsource = auto\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 7\\nbar_delimiter = 59\\n[smoothing]\\nnoise_reduction = 77\\n' > \"$cfg\"; exec cava -p \"$cfg\""
        ]
        stdout: SplitParser {
            onRead: data => {
                const nums = data.trim().split(";").filter(x => x.length > 0)
                if (nums.length === 0) return
                let out = ""
                let sum = 0
                for (let i = 0; i < nums.length; i++) {
                    const v = Math.max(0, Math.min(7, parseInt(nums[i]) || 0))
                    sum += v
                    out += root._cavaGlyphs[v]
                }
                root.cavaActive = sum > 0
                root.cavaBars = out
            }
        }
        onExited: {
            root.cavaActive = false
            root.cavaBars = ""
            cavaRestartTimer.restart()
        }
    }

    Timer {
        id: cavaRestartTimer
        interval: 3000
        onTriggered: {
            if (!cavaProc.running) cavaProc.running = true
        }
    }

    // =========================================================================
    // Power Profile (reuses ~/.config/waybar/Scripts/power-profile.sh read-only)
    // =========================================================================
    property string powerProfileText: "◉ balanced"
    property string powerProfileClass: "balanced"
    property string powerProfileTooltip: "Power profile: balanced\nClick to cycle profile"

    Process {
        id: powerProfileProc
        command: [root.home + "/.config/waybar/Scripts/power-profile.sh"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const obj = JSON.parse(data)
                    if (obj.text) root.powerProfileText = obj.text
                    if (obj.class) root.powerProfileClass = obj.class
                    if (obj.tooltip) root.powerProfileTooltip = obj.tooltip
                } catch (e) {}
            }
        }
    }

    Process {
        id: powerProfileCycleProc
        command: [root.home + "/.config/waybar/Scripts/power-profile.sh", "cycle"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const obj = JSON.parse(data)
                    if (obj.text) root.powerProfileText = obj.text
                    if (obj.class) root.powerProfileClass = obj.class
                    if (obj.tooltip) root.powerProfileTooltip = obj.tooltip
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!powerProfileProc.running) powerProfileProc.running = true
        }
    }

    function cyclePowerProfile() {
        if (!powerProfileCycleProc.running) powerProfileCycleProc.running = true
    }

    // =========================================================================
    // App Launcher
    // =========================================================================
    property bool launcherOpen: false

    function toggleLauncher() {
        launcherOpen = !launcherOpen
    }

    // =========================================================================
    // Region Screenshot Selector (grim + magick + wl-copy + swappy + tesseract)
    // =========================================================================
    property bool regionSelectorOpen: false
    property string regionMode: "save" // "save" | "copy" | "edit" | "ocr"
    property string regionFreezePath: "/tmp/qs-snip-freeze.png"
    property int regionFreezeSeq: 0

    function openRegionSelector(mode) {
        if (regionFreezeProc.running) return
        regionMode = mode || "save"
        regionSelectorOpen = false
        regionFreezeProc.running = true
    }

    Process {
        id: regionFreezeProc
        command: ["grim", root.regionFreezePath]
        onExited: code => {
            if (code === 0) {
                root.regionFreezeSeq++
                root.regionSelectorOpen = true
            }
        }
    }

    function executeRegionCapture(x, y, w, h, mode) {
        regionSelectorOpen = false
        if (w < 4 || h < 4) return
        const geom = `${Math.round(w)}x${Math.round(h)}+${Math.round(x)}+${Math.round(y)}`
        const src = regionFreezePath

        if (mode === "save") {
            const cmd =
                `mkdir -p "$HOME/Pictures/Screenshots"; ` +
                `out="$HOME/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png"; ` +
                `magick "${src}" -crop "${geom}" +repage "$out" && ` +
                `wl-copy < "$out" && ` +
                `notify-send -a "Screenshot" -i "$out" "Screenshot saved & copied" "$(basename "$out")"`
            run(cmd)
        } else if (mode === "copy") {
            const cmd =
                `out="/tmp/qs-snip-copy.png"; ` +
                `magick "${src}" -crop "${geom}" +repage "$out" && ` +
                `wl-copy < "$out" && ` +
                `notify-send -a "Screenshot" -i "$out" "Screenshot copied" "Copied to clipboard"`
            run(cmd)
        } else if (mode === "edit") {
            const cmd =
                `out="/tmp/qs-snip-edit.png"; ` +
                `magick "${src}" -crop "${geom}" +repage "$out" && ` +
                `swappy -f "$out"`
            run(cmd)
        } else if (mode === "ocr") {
            const cmd =
                `out="/tmp/qs-snip-ocr.png"; ` +
                `magick "${src}" -crop "${geom}" +repage "$out" && ` +
                `txt=$(tesseract "$out" stdout 2>/dev/null | sed '/^[[:space:]]*$/d'); ` +
                `if [ -n "$txt" ]; then printf '%s' "$txt" | wl-copy; notify-send -a "OCR" "Text copied" "$(printf '%s' "$txt" | head -c 120)"; ` +
                `else notify-send -a "OCR" "No text detected" "Try selecting a clearer region"; fi`
            run(cmd)
        }
    }

    // =========================================================================
    // Session / Power Overlay
    // =========================================================================
    property bool sessionMenuOpen: false

    function toggleSessionMenu() {
        sessionMenuOpen = !sessionMenuOpen
    }

    // =========================================================================
    // Wallpaper Selector (~/Pictures/Wallpaper + hyprpaper)
    // =========================================================================
    property bool wallpaperMenuOpen: false
    property string wallpaperMode: "grid" // "grid" | "coverflow" | "skew"
    property var wallpapers: []
    property string currentWallpaper: ""

    function toggleWallpaperMenu() {
        wallpaperMenuOpen = !wallpaperMenuOpen
        if (wallpaperMenuOpen) {
            loadWallpapers()
        }
    }

    function loadWallpapers() {
        if (!wallListProc.running) wallListProc.running = true
    }

    function applyWallpaper(path) {
        if (!path || path.length === 0) return
        currentWallpaper = path
        const escaped = path.replace(/'/g, "'\\''")
        const cmd =
            "p='" + escaped + "'; " +
            "cfg=\"$HOME/.config/hypr/hyprpaper.conf\"; " +
            "printf 'wallpaper {\\n  monitor = eDP-1\\n  path = %s\\n  fit_mode = cover\\n}\\nsplash = false\\n' \"$p\" > \"$cfg\"; " +
            "pkill -x hyprpaper 2>/dev/null || true; sleep 0.15; hyprpaper >/dev/null 2>&1 &"
        run(cmd)
    }

    Process {
        id: wallListProc
        property var _items: []
        command: [
            "bash", "-c",
            "cur=$(awk -F= '/^[[:space:]]*path[[:space:]]*=/{gsub(/^[[:space:]]+|[[:space:]]+$/, \"\", $2); print $2; exit}' \"$HOME/.config/hypr/hyprpaper.conf\" 2>/dev/null); " +
            "echo \"CUR|${cur}\"; " +
            "find \"$HOME/Pictures/Wallpaper\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | sort | sed 's/^/IMG|/'"
        ]
        onStarted: _items = []
        stdout: SplitParser {
            onRead: data => {
                if (data.startsWith("CUR|")) {
                    root.currentWallpaper = data.slice(4).trim()
                } else if (data.startsWith("IMG|")) {
                    const p = data.slice(4).trim()
                    if (p.length > 0) {
                        const base = p.split("/").pop()
                        wallListProc._items.push({ path: p, name: base })
                    }
                }
            }
        }
        onExited: {
            root.wallpapers = wallListProc._items.slice()
        }
    }

    // =========================================================================
    // Pacman Updates
    // =========================================================================
    property int pacmanUpdates: 0

    Process {
        id: pacmanProc
        command: ["bash", "-c", "checkupdates 2>/dev/null | wc -l"]
        stdout: SplitParser {
            onRead: data => {
                const n = parseInt(data.trim())
                if (!isNaN(n)) root.pacmanUpdates = n
            }
        }
    }

    Timer {
        interval: 3600 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!pacmanProc.running) pacmanProc.running = true
        }
    }

    // =========================================================================
    // System Resources: CPU, Temperature, Memory, Disk
    // =========================================================================
    property int cpuUsage: 0
    property int tempC: 0
    property int memUsage: 0
    property int diskUsage: 0

    property double _prevCpuTotal: 0
    property double _prevCpuIdle: 0

    Process {
        id: sysResProc
        command: [
            "bash", "-c",
            "cpu=$(head -n1 /proc/stat | awk '{total=$2+$3+$4+$5+$6+$7+$8; idle=$5+$6; print total, idle}'); " +
            "mem=$(free | awk '/^Mem:/ {printf \"%d\", ($3/$2)*100}'); " +
            "temp=0; " +
            "for f in /sys/class/hwmon/hwmon*/name; do " +
            "  n=$(cat \"$f\" 2>/dev/null); " +
            "  if [ \"$n\" = \"k10temp\" ] || [ \"$n\" = \"coretemp\" ]; then " +
            "    t=$(cat \"${f%/name}/temp1_input\" 2>/dev/null); " +
            "    if [ -n \"$t\" ]; then temp=$((t/1000)); break; fi; " +
            "  fi; " +
            "done; " +
            "if [ \"$temp\" -eq 0 ] && [ -r /sys/class/thermal/thermal_zone0/temp ]; then " +
            "  temp=$(($(cat /sys/class/thermal/thermal_zone0/temp)/1000)); " +
            "fi; " +
            "echo \"${cpu}|${mem}|${temp}\""
        ]
        stdout: SplitParser {
            onRead: data => {
                const parts = data.trim().split("|")
                if (parts.length >= 3) {
                    const cpuParts = parts[0].split(" ")
                    const total = parseFloat(cpuParts[0]) || 0
                    const idle = parseFloat(cpuParts[1]) || 0
                    if (root._prevCpuTotal > 0 && total > root._prevCpuTotal) {
                        const dt = total - root._prevCpuTotal
                        const di = idle - root._prevCpuIdle
                        root.cpuUsage = Math.max(0, Math.min(100, Math.round(((dt - di) / dt) * 100)))
                    }
                    root._prevCpuTotal = total
                    root._prevCpuIdle = idle
                    root.memUsage = parseInt(parts[1]) || 0
                    root.tempC = parseInt(parts[2]) || 0
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!sysResProc.running) sysResProc.running = true
        }
    }

    Process {
        id: diskProc
        command: ["bash", "-c", "df -P / | awk 'NR==2 {gsub(/%/, \"\", $5); print $5}'"]
        stdout: SplitParser {
            onRead: data => {
                const n = parseInt(data.trim())
                if (!isNaN(n)) root.diskUsage = n
            }
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!diskProc.running) diskProc.running = true
        }
    }
}
