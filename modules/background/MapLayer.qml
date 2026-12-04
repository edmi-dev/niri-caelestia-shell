// NIRI-PORT(F22): a layer that lies exactly on the map wallpaper's picture (fork-only file). The picture fills the
// screen and is cropped to it; what is put in here gets the picture's own frame, so the shore and the map's
// screentone fall where they do in the picture.

import QtQuick
import qs.services

Item {
    id: root

    default property alias content: frame.data
    readonly property size picture: MapWallpaper.pictureSize
    readonly property real zoom: Math.max(width / Math.max(1, picture.width), height / Math.max(1, picture.height))
    // The picture's width in the map's own units: the server draws 2.5 pixels to one
    readonly property real dpw: picture.width / 2.5

    clip: true

    Item {
        id: frame

        anchors.centerIn: parent
        width: root.picture.width * root.zoom
        height: root.picture.height * root.zoom
    }
}
