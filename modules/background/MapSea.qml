// NIRI-PORT(F22): the sea under the map wallpaper (fork-only file). The map server cuts the sea out of its
// pictures. Under them goes the water's colour, and over that, where the server said how the shore runs, the
// moving sea of shaders/mapsea.frag; it stands still while the animation is paused.

import QtQuick
import Caelestia.Config
import qs.services

MapLayer {
    id: root

    readonly property list<real> coast: MapWallpaper.coast
    // Where the wind blows to, as the camera of this turn sees it
    readonly property real windAngle: (MapWallpaper.windTo - GlobalConfig.background.mapWallpaper.turn * 90) * Math.PI / 180

    function stretch(i: int): vector4d {
        const c = coast;
        return c.length >= i * 4 + 4 ? Qt.vector4d(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]) : Qt.vector4d(0, 0, 0, 0);
    }

    Rectangle {
        anchors.fill: parent
        color: MapWallpaper.skyPaper
    }

    Loader {
        anchors.fill: parent
        active: MapWallpaper.seaFx

        sourceComponent: ShaderEffect {
            readonly property color ink: MapWallpaper.skyInk
            readonly property color paper: MapWallpaper.skyPaper
            readonly property size res: Qt.size(width, height)
            readonly property real dpw: root.dpw
            readonly property real tm: MapWallpaper.time
            readonly property real gale: Math.max(Math.min(1, Math.max(0, (MapWallpaper.wind - 4) / 36)), MapWallpaper.thundering ? 0.8 : 0)
            readonly property vector2d wdir: Qt.vector2d(Math.sin(root.windAngle), -Math.cos(root.windAngle))
            readonly property real wet: MapWallpaper.fxRain > 0 ? (MapWallpaper.pouring ? 2 : 1) : 0
            readonly property real haze: MapWallpaper.foggy ? 1 : 0
            readonly property vector4d s0: root.stretch(0)
            readonly property vector4d s1: root.stretch(1)
            readonly property vector4d s2: root.stretch(2)
            readonly property vector4d s3: root.stretch(3)
            readonly property vector4d s4: root.stretch(4)
            readonly property vector4d s5: root.stretch(5)
            readonly property vector4d s6: root.stretch(6)
            readonly property vector4d s7: root.stretch(7)
            readonly property vector4d s8: root.stretch(8)
            readonly property vector4d s9: root.stretch(9)
            readonly property vector4d s10: root.stretch(10)
            readonly property vector4d s11: root.stretch(11)
            readonly property vector4d s12: root.stretch(12)
            readonly property vector4d s13: root.stretch(13)
            readonly property vector4d s14: root.stretch(14)
            readonly property vector4d s15: root.stretch(15)

            blending: false
            fragmentShader: "qrc:/shaders/mapsea.frag.qsb"
        }
    }
}
