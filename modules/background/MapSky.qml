// NIRI-PORT(F22): the weather over the map wallpaper (fork-only file): clouds, fog, rain, snow, gusts and thunder
// of shaders/mapsky.frag, by what the weather service says and what the settings let through.

import QtQuick
import Caelestia.Config
import qs.services

MapLayer {
    id: root

    // Where the wind blows to, as the camera of this turn sees it
    readonly property real windAngle: (MapWallpaper.windTo - GlobalConfig.background.mapWallpaper.turn * 90) * Math.PI / 180
    readonly property real windX: MapWallpaper.wind < 1 ? -0.4 : Math.sin(windAngle)
    readonly property real across: (windX >= 0 ? 1 : -1) * (0.4 + 0.6 * Math.abs(windX))

    ShaderEffect {
        readonly property color ink: MapWallpaper.skyInk
        readonly property color paper: MapWallpaper.skyPaper
        readonly property color light: MapWallpaper.skyLight
        readonly property color dark: MapWallpaper.skyDark
        readonly property size res: Qt.size(width, height)
        readonly property real dpw: root.dpw
        readonly property real tm: MapWallpaper.time
        readonly property real cov: MapWallpaper.fxClouds
        readonly property vector2d wv: Qt.vector2d(Math.sin(root.windAngle) * MapWallpaper.driftSpeed, -0.5 * Math.cos(root.windAngle) * MapWallpaper.driftSpeed)
        readonly property real seed: MapWallpaper.seed
        readonly property real fog: MapWallpaper.fxFog ? 1 : 0
        readonly property real drift: root.across * MapWallpaper.driftSpeed
        readonly property real rain: MapWallpaper.fxRain
        readonly property real snow: MapWallpaper.fxSnow
        readonly property real lean: root.across * Math.max(0.08, Math.min(1, MapWallpaper.wind / 40))
        readonly property real gusts: MapWallpaper.fxGusts
        readonly property real side: root.windX >= 0 ? 1 : -1
        readonly property real thunder: MapWallpaper.fxThunder ? 1 : 0

        anchors.fill: parent
        fragmentShader: "qrc:/shaders/mapsky.frag.qsb"
    }
}
