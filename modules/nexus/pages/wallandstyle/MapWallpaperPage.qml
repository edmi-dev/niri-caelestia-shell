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
    readonly property var anim: cfg.animation

    // What an effect does; when it is on the map right now, or why it is not, that is said first
    function now(shown: bool, what: string, why: string): string {
        if (shown)
            return Tr.tr("On the map now · %1").arg(what);
        return why ? Tr.tr("%1 · %2").arg(what).arg(why) : what;
    }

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
        // NIRI-PORT(F23): what is missing is said here and set in the Server section below
        if (MapWallpaper.missing === "server")
            return Tr.tr("Not set up: enter the server's address below");
        if (MapWallpaper.missing === "tokenFile")
            return Tr.tr("Not set up: the token file below cannot be read");
        if (MapWallpaper.missing === "token")
            return Tr.tr("Not set up: enter the server's token below");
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

        // NIRI-PORT(F26): a mark where the place is
        ToggleRow {
            text: Tr.tr("Mark the place")
            subtext: !root.cfg.pin || !MapWallpaper.active || MapWallpaper.hasPin ? Tr.tr("A pin on the map where the place is") : Tr.tr("The map server is too old to say where the place is in the picture")
            checked: root.cfg.pin
            onToggled: root.cfg.pin = checked
        }

        // NIRI-PORT(F27): the map as wide as today went
        ToggleRow {
            text: Tr.tr("Follow my day")
            subtext: {
                if (!root.cfg.day)
                    return Tr.tr("The map takes in everywhere this device and the phone have been today");
                if (!MapWallpaper.dayWanted)
                    return Tr.tr("Only for a map of where this device or the phone is");
                if (MapWallpaper.dayUnsupported)
                    return Tr.tr("The map server is too old to follow the day");
                if (MapWallpaper.dayZoom <= 0)
                    return Tr.tr("Asking the map server where today went");
                return MapWallpaper.dayKm < 0.3 ? Tr.tr("Today stayed in one place") : Tr.tr("Today went %1 km across").arg(MapWallpaper.dayKm.toFixed(MapWallpaper.dayKm < 10 ? 1 : 0));
            }
            checked: root.cfg.day
            onToggled: root.cfg.day = checked
        }

        ToggleRow {
            visible: root.cfg.day
            text: Tr.tr("Draw the day's trail")
            subtext: Tr.tr("A line on the map from where the day began")
            checked: root.cfg.dayTrail
            onToggled: root.cfg.dayTrail = checked
        }

        SelectRow {
            label: Tr.tr("Scale")
            subtext: root.cfg.day ? Tr.tr("The closest the map gets on a day spent in one place") : Tr.tr("How much of the place the map takes in")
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

        // NIRI-PORT(F22): what the shell draws under and over the map, and when it stands still
        SectionHeader {
            text: Tr.tr("Animation")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Animate the map")
            subtext: {
                if (!root.anim.enabled)
                    return Tr.tr("The sea is a flat fill, nothing is drawn over the map");
                if (MapWallpaper.paused)
                    // TRANSLATORS: %1 = name of a power profile
                    return Tr.tr("Standing still: power profile “%1”").arg(PowerSwitch.currentProfile?.label || PowerSwitch.current);
                if (MapWallpaper.fps > 0)
                    // TRANSLATORS: %1 = number of frames a second
                    return Tr.tr("Moving now, %1 frames a second").arg(MapWallpaper.fps);
                return Tr.tr("Nothing to move in this weather");
            }
            checked: root.anim.enabled
            onToggled: root.anim.enabled = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Sea")
            subtext: root.now(MapWallpaper.seaFx, Tr.tr("Swells, surf, whitecaps in a wind, rings in the rain"), MapWallpaper.sea ? "" : Tr.tr("no sea in this picture"))
            checked: root.anim.sea
            onToggled: root.anim.sea = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Clouds")
            subtext: root.now(MapWallpaper.fxClouds > 0, Tr.tr("Drifting with the wind, more of them under an overcast sky"), "")
            checked: root.anim.clouds
            onToggled: root.anim.clouds = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Fog")
            subtext: root.now(MapWallpaper.fxFog, Tr.tr("Pale bands sliding across the map"), "")
            checked: root.anim.fog
            onToggled: root.anim.fog = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Rain")
            subtext: root.now(MapWallpaper.fxRain > 0, Tr.tr("Slanted streaks, from a drizzle to a downpour"), "")
            checked: root.anim.rain
            onToggled: root.anim.rain = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Snow")
            subtext: root.now(MapWallpaper.fxSnow > 0, Tr.tr("Flakes swaying down"), "")
            checked: root.anim.snow
            onToggled: root.anim.snow = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Gusts")
            subtext: root.now(MapWallpaper.fxGusts > 0, Tr.tr("Speed lines in a wind of 35 km/h and more"), "")
            checked: root.anim.wind
            onToggled: root.anim.wind = checked
        }

        ToggleRow {
            enabled: root.anim.enabled
            text: Tr.tr("Thunder")
            subtext: root.now(MapWallpaper.fxThunder, Tr.tr("Flashes and a bolt now and then in a thunderstorm"), "")
            checked: root.anim.thunder
            onToggled: root.anim.thunder = checked
        }

        StepperRow {
            last: PowerSwitch.profiles.length === 0
            label: Tr.tr("Frame rate limit")
            subtext: Tr.tr("Frames a second at most; the weather asks for 4 to 14")
            value: root.anim.fps
            from: 1
            to: 30
            stepSize: 1
            onMoved: v => root.anim.fps = v
        }

        SelectRow {
            visible: PowerSwitch.profiles.length > 0
            last: true
            label: Tr.tr("Stand still to save power")
            subtext: Tr.tr("In this power profile and thriftier ones nothing moves")
            menuOnTop: true
            menuItems: [neverPause, ...pauseItems.instances]
            active: menuItems.find(i => i.value === root.anim.pauseProfile) ?? neverPause
            onSelected: item => root.anim.pauseProfile = item.value

            MenuItem {
                id: neverPause

                text: Tr.trCtx("Never", "pause the map animation")
                icon: "all_inclusive"
                value: ""
            }

            Variants {
                id: pauseItems

                model: PowerSwitch.profiles

                MenuItem {
                    required property var modelData

                    text: modelData.label || modelData.name
                    icon: modelData.icon
                    value: modelData.name
                }
            }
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
            subtext: MapWallpaper.configured ? Tr.tr("Shared with the phone: anchor, use for the weather, delete") : Tr.tr("Set the server up below first")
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
            label: Tr.tr("Address")
            subtext: MapWallpaper.envServer ? Tr.tr("Empty: the one from the map scripts' server.env") : Tr.tr("Where the map server answers")
            placeholderText: MapWallpaper.envServer || "http://10.0.0.6:8788"
            value: root.cfg.server
            onEditingFinished: v => root.cfg.server = v.trim()
        }

        // NIRI-PORT(F23): the token is typed here (kept in the state directory, not in shell.json) or read from a file
        TextFieldRow {
            label: Tr.tr("Token")
            subtext: {
                if (MapWallpaper.tokenSource === "file")
                    return Tr.tr("Not used: the token file below is");
                if (MapWallpaper.tokenSource === "saved")
                    return Tr.tr("Kept on this device; clear it to forget");
                if (MapWallpaper.tokenSource === "env")
                    return Tr.tr("Empty: the one from the map scripts' server.env");
                return Tr.tr("The map server's token, or name a file below");
            }
            errorText: Tr.tr("Unable to save the token")
            placeholderText: Tr.tr("Not set")
            value: MapWallpaper.savedToken
            maximumLength: 512
            Component.onCompleted: field.echoMode = TextInput.Password
            onEditingFinished: v => {
                if (v.trim() !== MapWallpaper.savedToken)
                    field.isError = !MapWallpaper.saveToken(v);
            }
        }

        TextFieldRow {
            last: true
            label: Tr.tr("Token file")
            subtext: {
                if (MapWallpaper.tokenFileUnread)
                    return Tr.tr("Cannot be read: %1").arg(MapWallpaper.tokenFile);
                if (!root.cfg.tokenFile && MapWallpaper.tokenFile)
                    return Tr.tr("From $CAELESTIA_MAP_TOKEN_FILE");
                return Tr.tr("A file holding only the token, such as an agenix secret");
            }
            placeholderText: MapWallpaper.tokenFile || "/run/agenix/mangamapd-token"
            value: root.cfg.tokenFile
            onEditingFinished: v => root.cfg.tokenFile = v.trim()
        }
    }
}
