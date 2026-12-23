pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string colorsPath: Quickshell.env("HOME") + "/.local/state/quickshell/user/generated/colors.json"

    // Material 3 palette — live-loaded from inir's generated colors.json with exact fallback
    property var palette: ({
        primary: "#6fa0e9",
        on_primary: "#1c1d1f",
        primary_container: "#1d2e49",
        on_primary_container: "#cbe0ff",
        secondary: "#b6c5dc",
        on_secondary: "#1c1d1f",
        secondary_container: "#272e39",
        on_secondary_container: "#cbe0ff",
        tertiary: "#f4b674",
        on_tertiary: "#1e1d1b",
        tertiary_container: "#432600",
        on_tertiary_container: "#ffd6ab",
        error: "#f49287",
        on_error: "#1f1c1c",
        error_container: "#49201c",
        on_error_container: "#ffd2cc",
        success: "#6fc884",
        on_success: "#213528",
        success_container: "#374B3E",
        on_success_container: "#D1E9D6",
        background: "#111113",
        on_background: "#f5f5f7",
        surface: "#111113",
        on_surface: "#f5f5f7",
        surface_dim: "#08080a",
        surface_bright: "#1d1d1f",
        surface_variant: "#27272a",
        on_surface_variant: "#9e9ea2",
        surface_container_lowest: "#0e0e0f",
        surface_container_low: "#18181a",
        surface_container: "#1e1e21",
        surface_container_high: "#27272a",
        surface_container_highest: "#303033",
        outline: "#7f7f83",
        outline_variant: "#4a4a4d"
    })

    FileView {
        id: colorsFile
        path: root.colorsPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (parsed && typeof parsed === "object") {
                    root.palette = Object.assign({}, root.palette, parsed)
                }
            } catch (e) {
                console.warn("Theme: failed to parse colors.json:", e)
            }
        }
    }

    // IMPORTANT: Always prefix with `col` (like inir) to avoid QML `onXxx` signal handler collisions!
    readonly property color colPrimary: palette.primary
    readonly property color colOnPrimary: palette.on_primary
    readonly property color colPrimaryContainer: palette.primary_container
    readonly property color colOnPrimaryContainer: palette.on_primary_container

    readonly property color colSecondary: palette.secondary
    readonly property color colOnSecondary: palette.on_secondary
    readonly property color colSecondaryContainer: palette.secondary_container
    readonly property color colOnSecondaryContainer: palette.on_secondary_container

    readonly property color colTertiary: palette.tertiary
    readonly property color colOnTertiary: palette.on_tertiary
    readonly property color colTertiaryContainer: palette.tertiary_container
    readonly property color colOnTertiaryContainer: palette.on_tertiary_container

    readonly property color colError: palette.error
    readonly property color colOnError: palette.on_error
    readonly property color colErrorContainer: palette.error_container
    readonly property color colOnErrorContainer: palette.on_error_container

    readonly property color colSuccess: palette.success
    readonly property color colOnSuccess: palette.on_success
    readonly property color colSuccessContainer: palette.success_container
    readonly property color colOnSuccessContainer: palette.on_success_container

    readonly property color colSurface: palette.surface
    readonly property color colOnSurface: palette.on_surface
    readonly property color colOnSurfaceVariant: palette.on_surface_variant
    readonly property color colSurfaceContainerLowest: palette.surface_container_lowest
    readonly property color colSurfaceContainerLow: palette.surface_container_low
    readonly property color colSurfaceContainer: palette.surface_container
    readonly property color colSurfaceContainerHigh: palette.surface_container_high
    readonly property color colSurfaceContainerHighest: palette.surface_container_highest
    readonly property color colOutline: palette.outline
    readonly property color colOutlineVariant: palette.outline_variant

    // Typography matching inir
    readonly property string fontFamily: "Gabarito"
    readonly property string monoFontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeNormal: 12
    readonly property int fontSizeIcon: 13

    // Sleek inir M3 bar geometry
    readonly property int barHeight: 36
    readonly property int islandHeight: 32
    readonly property int chipHeight: 24
    readonly property int barMarginHorizontal: 8
    readonly property int barMarginTop: 5
    readonly property int groupSpacing: 4
    readonly property int itemSpacing: 2

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a)
    }

    function mix(c1, c2, ratio) {
        const r = Math.max(0, Math.min(1, ratio))
        return Qt.rgba(
            c1.r * (1 - r) + c2.r * r,
            c1.g * (1 - r) + c2.g * r,
            c1.b * (1 - r) + c2.b * r,
            c1.a * (1 - r) + c2.a * r
        )
    }
}
