pragma Singleton

// NIRI-PORT(F20): where this device is, from GeoClue2 (fork-only file). Checked once on start and then every
// `services.locationInterval` minutes; between checks GeoClue is stopped. Weather and the map wallpaper read it.
// NIRI-PORT(F25): places of one's own, kept with the Wi-Fi access points heard there. One chosen by hand, or else
// the one whose access points are around now, stands in for GeoClue's fix.

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.Services
import qs.utils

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
    readonly property bool pending: !place && useGeoclue && !attempted
    // "GeoClue" in the config, not "Auto": no IP lookup, even when there is no fix
    readonly property bool strict: provider === LocationProvider.GeoClue
    property bool attempted

    // Saved places: [{name, lat, lon, aps: [{bssid, ssid}]}]
    property list<var> places
    // The name of the place chosen by hand; "": by Wi-Fi, else GeoClue
    property string selected
    // The access points around, strongest first: [{bssid, ssid, signal}]
    property list<var> seen
    property bool loaded

    readonly property var manual: selected ? (places.find(p => p.name === selected) ?? null) : null
    // The place most of whose access points are heard now. Access points are told apart by address (BSSID):
    // a name (SSID) is shared by every router of a provider or a chain.
    readonly property var matched: {
        if (seen.length === 0)
            return null;

        const near = new Set(seen.map(a => a.bssid));
        let best = null;
        let most = 0;
        for (const p of places) {
            const n = (p.aps ?? []).filter(a => near.has(a.bssid)).length;
            if (n > most) {
                best = p;
                most = n;
            }
        }
        return best;
    }
    readonly property var place: manual ?? matched
    // "manual", "wifi" or ""
    readonly property string placeSource: manual ? "manual" : matched ? "wifi" : ""

    // "lat,lon", or "" while there is no fix
    readonly property string coords: rounded(5)

    // "lat,lon" rounded to `digits` decimals (2: about a kilometre), so a jittering fix doesn't look like a move
    function rounded(digits: int): string {
        if (place)
            return `${Number(place.lat).toFixed(digits)},${Number(place.lon).toFixed(digits)}`;
        return useGeoclue && valid ? `${latitude.toFixed(digits)},${longitude.toFixed(digits)}` : "";
    }

    function refresh(): void {
        scan();
        // A place stands in for the fix: nothing to ask GeoClue for
        if (useGeoclue && !place)
            geoclue.refresh();
    }

    function scan(): void {
        if (places.length > 0 || wanted)
            scanProc.running = true;
    }

    // Something shows the access points (the settings): scan even with no places saved
    property bool wanted
    onWantedChanged: scan()

    function parseScan(text: string): void {
        const aps = [];
        for (const line of text.split("\n")) {
            // nmcli -t escapes the colons of a value: AA\:BB\:CC\:DD\:EE\:FF:name:70
            const m = line.match(/^((?:[0-9A-Fa-f]{2}\\:){5}[0-9A-Fa-f]{2}):(.*):(\d+)$/);
            if (m)
                aps.push({
                    bssid: m[1].replace(/\\:/g, ":").toUpperCase(),
                    ssid: m[2].replace(/\\(.)/g, "$1"),
                    signal: Number(m[3])
                });
        }
        aps.sort((a, b) => b.signal - a.signal);
        seen = aps;
    }

    // The access points worth remembering a place by: the strongest ones, the far ones come and go
    function heard(): list<var> {
        return seen.slice(0, 12).map(a => ({
                    bssid: a.bssid,
                    ssid: a.ssid
                }));
    }

    function store(): void {
        if (loaded)
            storage.setText(JSON.stringify({
                selected,
                places
            }, null, 2));
    }

    // Saves a place under a name. `at` is "lat,lon"; empty: where this device is (`fallback` when there is no
    // fix), with the access points around. A place of that name is replaced. False when there is nothing to save.
    function save(name: string, at: string, fallback: string): bool {
        name = name.trim();
        const here = !at.trim();
        // Where the device is, not the place standing in for it
        const fix = useGeoclue && valid ? `${latitude},${longitude}` : fallback;
        const [lat, lon] = (here ? fix : at).split(",").map(s => Number(s.trim()));
        if (!name || !Number.isFinite(lat) || !Number.isFinite(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180)
            return false;

        const old = places.find(p => p.name === name);
        const entry = {
            name,
            lat,
            lon,
            aps: here ? heard() : (old?.aps ?? [])
        };
        places = old ? places.map(p => p.name === name ? entry : p) : [...places, entry];
        store();
        return true;
    }

    // How the last add() went: "", "looking", "saved", "noname", "nofix" or "notfound"
    property string addStatus
    // Addresses found for what is being typed: [{label, lat, lon}]
    property list<var> suggestions
    property string asked

    // Streets and houses are looked up at Photon (photon.komoot.io, OpenStreetMap's data), which is made for
    // search as one types. It names places in the local language, or in English, German or French when asked.
    function lookup(text: string, count: int, done: var): void {
        const lang = Qt.locale().name.split("_")[0];
        const url = `https://photon.komoot.io/api/?q=${encodeURIComponent(text)}&limit=${count}${["en", "de", "fr"].includes(lang) ? `&lang=${lang}` : ""}`;
        Requests.get(url, body => {
            const found = [];
            try {
                for (const f of JSON.parse(body).features ?? []) {
                    const p = f.properties ?? {};
                    const [lon, lat] = f.geometry?.coordinates ?? [];
                    if (!Number.isFinite(lat) || !Number.isFinite(lon))
                        continue;
                    const street = [p.street, p.housenumber].filter(s => s).join(" ");
                    const parts = [p.name, street, p.city ?? p.county ?? p.state, p.country].filter(s => s);
                    found.push({
                        label: [...new Set(parts)].join(", "),
                        lat,
                        lon
                    });
                }
            } catch (e) {
                console.warn(lc, `Unable to parse the address lookup: ${e}`);
            }
            done(found);
        }, error => {
            console.warn(lc, `Address lookup failed: ${error}`);
            done([]);
        });
    }

    // Asks for addresses like the text once the typing has paused; none for coordinates or a couple of letters
    function suggest(text: string): void {
        asked = text.trim();
        if (asked.length < 3 || isCoords(asked)) {
            suggestTimer.stop();
            suggestions = [];
        } else {
            suggestTimer.restart();
        }
    }

    function isCoords(text: string): bool {
        return /^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$/.test(text.trim());
    }

    // Saves a place from what was typed and chooses it: `where` is "lat,lon", an address (the first one found
    // for it) or empty for where this device is. `done` is called once it is saved.
    function add(name: string, where: string, fallback: string, done: var): void {
        name = name.trim();
        where = where.trim();
        if (!name) {
            addStatus = "noname";
            return;
        }

        const finish = ok => {
            addStatus = ok ? "saved" : where ? "notfound" : "nofix";
            if (!ok)
                return;
            // A place entered by hand is the one meant; one saved on the spot is found by its Wi-Fi anyway
            if (where)
                select(name);
            suggest("");
            if (done)
                done();
        };

        if (!where || isCoords(where)) {
            finish(save(name, where, fallback));
            return;
        }

        addStatus = "looking";
        lookup(where, 1, found => finish(found.length > 0 && save(name, `${found[0].lat},${found[0].lon}`, "")));
    }

    // Remembers the access points around as this place's (empty list when `forget`)
    function rememberWifi(name: string, forget: bool): void {
        places = places.map(p => p.name === name ? Object.assign({}, p, {
                aps: forget ? [] : heard()
            }) : p);
        store();
    }

    function remove(name: string): void {
        places = places.filter(p => p.name !== name);
        if (selected === name)
            selected = "";
        store();
    }

    // "" for auto
    function select(name: string): bool {
        if (name && !places.some(p => p.name === name))
            return false;
        selected = name;
        store();
        return true;
    }

    onUseGeoclueChanged: {
        if (useGeoclue)
            Qt.callLater(refresh);
    }
    onPlaceChanged: {
        // Back to GeoClue: its fix may be from before the place took over
        if (!place && useGeoclue)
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
        running: root.useGeoclue || root.places.length > 0
        repeat: true
        onTriggered: root.refresh()
    }

    // What NetworkManager heard at its last scan; it scans on its own, so none is asked for
    Process {
        id: scanProc

        command: ["nmcli", "-t", "-f", "BSSID,SSID,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: root.parseScan(text)
        }
    }

    // Joining or leaving a network is the surest sign of a move
    Process {
        running: root.places.length > 0
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: line => {
                if (/connected|disconnected|unavailable/.test(line))
                    rescan.restart();
            }
        }
    }

    Timer {
        id: rescan

        interval: 5000
        onTriggered: root.scan()
    }

    Timer {
        id: suggestTimer

        interval: 450
        onTriggered: {
            const text = root.asked;
            root.lookup(text, 5, found => {
                // Typed on since: the answer is for something else
                if (text === root.asked)
                    root.suggestions = found;
            });
        }
    }

    FileView {
        id: storage

        path: `${Paths.state}/places.json`
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                root.places = (data.places ?? []).filter(p => p && p.name && Number.isFinite(p.lat) && Number.isFinite(p.lon));
                root.selected = data.selected ?? "";
            } catch (e) {
                console.warn(lc, `Unable to parse the saved places: ${e}`);
            }
            root.loaded = true;
            root.scan();
        }
        onLoadFailed: root.loaded = true
    }

    IpcHandler {
        // A saved place's name; "auto" or "": by Wi-Fi, else GeoClue
        function place(name: string): string {
            return root.select(name === "auto" ? "" : name) ? "ok" : `no place named ${name}`;
        }

        // `where`: "lat,lon", a city's name, or "" for where this device is
        function add(name: string, where: string): void {
            root.add(name, where, "", null);
        }

        // The addresses found for a text, after `suggest`
        function suggest(text: string): void {
            root.suggest(text);
        }

        function suggestions(): string {
            return root.suggestions.map(s => `${s.label}\t${s.lat},${s.lon}`).join("\n");
        }

        function list(): string {
            return root.places.map(p => `${p.name}\t${p.lat},${p.lon}\t${(p.aps ?? []).length} access points`).join("\n");
        }

        function status(): string {
            if (root.place)
                return `${root.place.name} (${root.placeSource}) ${root.coords}`;
            return root.coords ? `fix ${root.coords} ±${Math.round(root.accuracy)} m` : "no fix";
        }

        target: "location"
    }

    LoggingCategory {
        id: lc

        name: "caelestia.qml.services.location"
        defaultLogLevel: LoggingCategory.Info
    }
}
