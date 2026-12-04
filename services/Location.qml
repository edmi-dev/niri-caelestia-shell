pragma Singleton

// NIRI-PORT(F20): where this device is, from GeoClue2 (fork-only file). Checked once on start and then every
// `services.locationInterval` minutes; between checks GeoClue is stopped. Weather and the map wallpaper read it.

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services

Singleton {
    id: root

    readonly property int provider: GlobalConfig.services.locationProvider
    readonly property alias available: geoclue.available
    // GeoClue is the source: wanted by the config and present on the bus
    readonly property bool useGeoclue: provider !== LocationProvider.Ip && geoclue.available
    readonly property alias busy: geoclue.busy
    readonly property alias valid: geoclue.valid
    readonly property alias latitude: geoclue.latitude
    readonly property alias longitude: geoclue.longitude
    readonly property alias accuracy: geoclue.accuracy
    readonly property alias error: geoclue.error
    // The first check hasn't ended yet: don't fall back to the IP lookup before it does
    readonly property bool pending: useGeoclue && !attempted
    // "GeoClue" in the config, not "Auto": no IP lookup, even when there is no fix
    readonly property bool strict: provider === LocationProvider.GeoClue
    property bool attempted

    // "lat,lon", or "" while there is no fix
    readonly property string coords: useGeoclue && valid ? `${latitude.toFixed(5)},${longitude.toFixed(5)}` : ""

    // "lat,lon" rounded to `digits` decimals (2: about a kilometre), so a jittering fix doesn't look like a move
    function rounded(digits: int): string {
        return useGeoclue && valid ? `${latitude.toFixed(digits)},${longitude.toFixed(digits)}` : "";
    }

    function refresh(): void {
        if (useGeoclue)
            geoclue.refresh();
    }

    onUseGeoclueChanged: {
        if (useGeoclue)
            Qt.callLater(refresh);
    }

    GeoClue {
        id: geoclue

        desktopId: "caelestia-shell"
        onBusyChanged: {
            if (!busy)
                root.attempted = true;
        }
    }

    Timer {
        interval: Math.max(1, GlobalConfig.services.locationInterval) * 60000
        running: root.useGeoclue
        repeat: true
        onTriggered: root.refresh()
    }
}
