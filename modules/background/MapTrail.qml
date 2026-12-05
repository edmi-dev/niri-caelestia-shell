// NIRI-PORT(F27): where the day went, drawn on the map wallpaper (fork-only file): a line for each device that
// moved today, from where its day began (a ring) to where it is. The server says where the lines run in the picture.

import QtQuick
import QtQuick.Shapes
import Caelestia.Config
import qs.services

MapLayer {
    id: root

    readonly property color accent: `#${MapWallpaper.hex(GlobalConfig.background.mapWallpaper.accent, Colours.palette.m3primary)}`
    readonly property real line: Math.max(3, Math.round(height / 270))

    Repeater {
        model: MapWallpaper.trail

        Item {
            id: trail

            required property var modelData
            readonly property list<point> points: modelData.map(p => Qt.point(p[0] * width, p[1] * height))

            anchors.fill: parent

            Shape {
                anchors.fill: parent
                visible: trail.points.length > 1
                preferredRendererType: Shape.CurveRenderer

                // Paper along the line, to part it from the map's own ink
                ShapePath {
                    strokeColor: Qt.alpha(MapWallpaper.skyPaper, 0.85)
                    strokeWidth: root.line * 2.4
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathPolyline {
                        path: trail.points
                    }
                }

                ShapePath {
                    strokeColor: root.accent
                    strokeWidth: root.line
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathPolyline {
                        path: trail.points
                    }
                }
            }

            // Where the day began
            Rectangle {
                x: trail.points[0].x - width / 2
                y: trail.points[0].y - height / 2
                visible: trail.points.length > 1
                width: root.line * 3.4
                height: width
                radius: width / 2
                color: MapWallpaper.skyPaper
                border.width: root.line
                border.color: root.accent
            }
        }
    }
}
