// NIRI-PORT(F26): a mark on the map wallpaper where its place is (fork-only file). The picture is of the place's
// square of the map, not centred on the place, so the server says where in the picture the place is.

import QtQuick
import Caelestia.Config
import qs.services

MapLayer {
    id: root

    readonly property color accent: `#${MapWallpaper.hex(GlobalConfig.background.mapWallpaper.accent, Colours.palette.m3primary)}`
    readonly property real size: Math.max(14, Math.round(height / 55))

    Item {
        x: MapWallpaper.pin.x * parent.width
        y: MapWallpaper.pin.y * parent.height

        // How far around the place is meant: a still ring, wide and faint
        Rectangle {
            anchors.centerIn: parent
            width: root.size * 3.2
            height: width
            radius: width / 2
            // Lying on the ground, as the map is seen from above at an angle
            transform: Scale {
                origin.y: root.size * 1.6
                yScale: 0.5
            }
            color: Qt.alpha(root.accent, 0.22)
            border.width: Math.max(1, root.size / 10)
            border.color: Qt.alpha(root.accent, 0.6)
        }

        // The pin: a head on a stem, standing on the place
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.verticalCenter
            width: Math.max(2, root.size / 5)
            height: root.size * 1.3
            color: MapWallpaper.skyInk
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -root.size * 1.5
            width: root.size
            height: width
            radius: width / 2
            color: root.accent
            border.width: Math.max(2, root.size / 6)
            border.color: MapWallpaper.skyInk
        }
    }
}
