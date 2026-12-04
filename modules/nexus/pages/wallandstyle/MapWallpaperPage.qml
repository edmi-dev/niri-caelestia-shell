pragma ComponentBehavior: Bound

// NIRI-PORT(F21): settings of the map wallpaper and the places saved on the map server (fork-only file)

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property var cfg: GlobalConfig.background.mapWallpaper

    // As the phone's page names them: the closest map is ×2
    readonly property list<MenuItem> zoomItems: [
        MenuItem {
            text: "×2"
            value: 1
        },
        MenuItem {
            text: "×1"
            value: 2
        },
        MenuItem {
            text: "×0.5"
            value: 3
        }
    ]

    readonly property list<MenuItem> turnItems: [
        MenuItem {
            text: Tr.trCtx("North", "map camera direction")
            value: 0
        },
        MenuItem {
            text: Tr.trCtx("East", "map camera direction")
            value: 1
        },
        MenuItem {
            text: Tr.trCtx("South", "map camera direction")
            value: 2
        },
        MenuItem {
            text: Tr.trCtx("West", "map camera direction")
            value: 3
        }
    ]

    readonly property string statusText: {
        if (!cfg.enabled)
            return Tr.tr("An isometric map of a place, drawn by the map server");
        if (!MapWallpaper.configured)
            return Tr.tr("No server or token: see ~/.config/manga-isomap/server.env");
        if (MapWallpaper.status === "loading")
            return Tr.tr("Asking the server…");
        if (MapWallpaper.status === "drawing")
            return Tr.tr("The server is drawing this place, it takes a minute or two…");
        if (MapWallpaper.status === "error")
            // TRANSLATORS: %1 = error message
            return Tr.tr("No map: %1").arg(MapWallpaper.error);
        return Tr.tr("Shown in place of the chosen wallpaper");
    }

    title: Tr.tr("Map wallpaper")
    isSubPage: true

    Component.onCompleted: MapWallpaper.loadPlaces()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Variants {
            id: placeItems

            model: MapWallpaper.places

            MenuItem {
                required property var modelData

                text: modelData.n
                value: modelData.n
                icon: modelData.anchor ? "anchor" : "location_on"
            }
        }

        ToggleRow {
            first: true
            text: Tr.tr("Map wallpaper")
            subtext: root.statusText
            checked: root.cfg.enabled
            onToggled: root.cfg.enabled = checked
        }

        SelectRow {
            label: Tr.tr("Place")
            subtext: Tr.tr("What the map shows")
            menuItems: [herePlace, phonePlace, ...placeItems.instances]
            active: menuItems.find(i => i.value.toLowerCase() === root.cfg.place.trim().toLowerCase()) ?? null
            fallbackIcon: "location_on"
            fallbackText: root.cfg.place
            onSelected: item => root.cfg.place = item.value

            MenuItem {
                id: herePlace

                text: Tr.tr("This device")
                icon: "my_location"
                value: ""
            }

            MenuItem {
                id: phonePlace

                text: Tr.tr("Phone")
                icon: "smartphone"
                value: "phone"
            }
        }

        SelectRow {
            label: Tr.tr("Scale")
            subtext: Tr.tr("How much of the place the map takes in")
            menuItems: root.zoomItems
            active: root.zoomItems.find(i => i.value === root.cfg.zoom) ?? root.zoomItems[1]
            onSelected: item => root.cfg.zoom = item.value
        }

        SelectRow {
            label: Tr.tr("Camera")
            subtext: Tr.tr("Which way the map is looked at")
            menuItems: root.turnItems
            active: root.turnItems.find(i => i.value === root.cfg.turn) ?? root.turnItems[0]
            onSelected: item => root.cfg.turn = item.value
        }

        ToggleRow {
            last: root.cfg.hour < 0
            text: Tr.tr("Light by time of day")
            subtext: Tr.tr("The map is lit for the current hour and turns dark at night")
            checked: root.cfg.hour < 0
            onToggled: root.cfg.hour = checked ? -1 : new Date().getHours()
        }

        StepperRow {
            visible: root.cfg.hour >= 0
            last: true
            label: Tr.tr("Hour")
            subtext: Tr.tr("The hour the map is always lit for")
            value: Math.max(0, root.cfg.hour)
            from: 0
            to: 23
            stepSize: 1
            onMoved: v => root.cfg.hour = v
        }

        // Saved places
        SectionHeader {
            text: Tr.tr("Saved places")
        }

        Repeater {
            model: MapWallpaper.places

            ConnectedRect {
                id: place

                required property var modelData
                required property int index

                Layout.fillWidth: true
                first: index === 0
                implicitHeight: placeRow.implicitHeight + Tokens.padding.medium * 2

                RowLayout {
                    id: placeRow

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Tokens.padding.largeIncreased
                    anchors.rightMargin: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.small

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: place.modelData.n
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: `${Number(place.modelData.la).toFixed(4)}, ${Number(place.modelData.lo).toFixed(4)}`
                            color: Colours.palette.m3outline
                            font: Tokens.font.label.small
                            elide: Text.ElideRight
                        }
                    }

                    // An anchor: within a couple of kilometres of it the phone's map stands on it
                    IconButton {
                        icon: "anchor"
                        type: IconButton.Tonal
                        isToggle: true
                        checked: place.modelData.anchor ?? false
                        onClicked: MapWallpaper.setAnchor(place.modelData.n, !(place.modelData.anchor ?? false))
                    }

                    IconButton {
                        icon: "sunny"
                        type: IconButton.Text
                        onClicked: GlobalConfig.services.weatherLocation = `${place.modelData.la},${place.modelData.lo}`
                    }

                    IconButton {
                        icon: "delete"
                        type: IconButton.Text
                        onClicked: MapWallpaper.removePlace(place.modelData.n)
                    }
                }
            }
        }

        TextFieldRow {
            id: newPlace

            first: MapWallpaper.places.length === 0
            last: true
            label: Tr.tr("Save where this device is")
            subtext: MapWallpaper.configured ? Tr.tr("Shared with the phone: anchor, use for the weather, delete") : Tr.tr("Needs the map server")
            placeholderText: Tr.tr("Name")
            maximumLength: 100
            onEditingFinished: v => {
                if (v.trim() && MapWallpaper.savePlace(v, ""))
                    clear();
            }
        }

        // Server
        SectionHeader {
            text: Tr.tr("Server")
        }

        TextFieldRow {
            first: true
            last: true
            label: Tr.tr("Address")
            subtext: Tr.tr("Empty: SERVER from ~/.config/manga-isomap/server.env; the token is read from there")
            placeholderText: MapWallpaper.envServer || "http://10.0.0.6:8788"
            value: root.cfg.server
            onEditingFinished: v => root.cfg.server = v.trim()
        }
    }
}
