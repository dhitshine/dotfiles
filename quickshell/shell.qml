//@ pragma UseQApplication
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

import Quickshell
import Quickshell.Io
import "components"

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    WifiPopup {}
    BluetoothPopup {}
    AudioPopup {}
    OsdPopup {}
    NotificationPopup {}
    WallpaperPopup {}
    SessionOverlay {}
    RegionSelector {}
    AppLauncher {}

    IpcHandler {
        target: "launcher"
        function toggle(): void {
            Services.toggleLauncher()
        }
    }

    IpcHandler {
        target: "bluetooth"
        function toggle(): void {
            Services.toggleBtMenu()
        }
    }

    IpcHandler {
        target: "screenshot"
        function open(): void {
            Services.openRegionSelector("save")
        }
        function copy(): void {
            Services.openRegionSelector("copy")
        }
        function edit(): void {
            Services.openRegionSelector("edit")
        }
        function ocr(): void {
            Services.openRegionSelector("ocr")
        }
    }

    IpcHandler {
        target: "audio"
        function toggle(): void {
            Services.toggleAudioMenu()
        }
    }

    IpcHandler {
        target: "session"
        function toggle(): void {
            Services.toggleSessionMenu()
        }
    }

    IpcHandler {
        target: "wifi"
        function toggle(): void {
            Services.toggleWifiMenu()
        }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void {
            Services.toggleWallpaperMenu()
        }
        function setMode(mode: string): void {
            Services.wallpaperMode = mode
        }
    }
}
