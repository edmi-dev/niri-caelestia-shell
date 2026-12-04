pragma Singleton

// NIRI-PORT(F21): the map server's isometric map as the wallpaper (fork-only file). The server (mangamapd from
// amo-launcher-pixel) draws the place in the colour scheme's colours, lit for the hour; this asks for a picture
// of the largest screen's size whenever the place, the hour, the colours or the settings change, keeps the
// pictures in the cache and hands the current one to Wallpapers. The server's address and token come from
// ~/.config/manga-isomap/server.env (SERVER=, TOKEN=), the file the map's own scripts use.

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.Services
import qs.services
import qs.utils

Singleton {
    id: root

    readonly property var cfg: GlobalConfig.background.mapWallpaper
    readonly property bool enabled: cfg.enabled
    readonly property string dir: `${Paths.cache}/mapwallpaper`

    property string envServer
    property string envToken
    readonly property string server: (cfg.server.trim() || envServer).replace(/\/+$/, "")
    readonly property bool configured: server !== "" && envToken !== ""

    // The picture shown, "" until the first one has arrived
    property string path
    readonly property bool active: enabled && path !== ""
    // "", "loading", "drawing" (the server hasn't drawn the place yet) or "error"
    property string status
    property string error
    // The places saved on the server, shared with the phone: [{n, la, lo, anchor, r}]
    property list<var> places

    property int hourNow: new Date().getHours()
    // Changes every `services.locationInterval` minutes: the phone moves without the request changing
    property int bucket
    property int generation
    property int tries

    readonly property string placeName: cfg.place.trim()
    readonly property bool followsPhone: placeName.toLowerCase() === "phone"

    // Where this device is: GeoClue's fix, else what the weather goes by
    readonly property string here: {
        const coords = Location.rounded(3) || Weather.loc;
        return coords ? toQuery(coords) : "";
    }
    readonly property string where: {
        if (!placeName)
            return here;
        if (/^-?\d+(\.\d+)?\s*,\s*-?\d+(\.\d+)?$/.test(placeName))
            return toQuery(placeName);
        return `at=${encodeURIComponent(placeName)}`;
    }
    readonly property size pixels: {
        let w = 0;
        let h = 0;
        for (const s of Quickshell.screens) {
            const sw = Math.round(s.width * s.devicePixelRatio);
            const sh = Math.round(s.height * s.devicePixelRatio);
            if (sw * sh > w * h) {
                w = sw;
                h = sh;
            }
        }
        // The server draws up to 8000 pixels a side
        return w > 0 && h > 0 ? Qt.size(Math.min(w, 8000), Math.min(h, 8000)) : Qt.size(1920, 1080);
    }
    readonly property string query: {
        if (!enabled || !where)
            return "";
        const hour = cfg.hour >= 0 && cfg.hour <= 23 ? cfg.hour : hourNow;
        const zoom = Math.max(1, Math.min(3, cfg.zoom));
        const turn = Math.max(0, Math.min(3, cfg.turn));
        const ink = hex(cfg.ink, Colours.palette.m3onSurface);
        const paper = hex(cfg.paper, Colours.palette.m3surface);
        const accent = hex(cfg.accent, Colours.palette.m3primary);
        return `w=${pixels.width}&h=${pixels.height}&zoom=${zoom}&turn=${turn}&hour=${hour}&ink=${ink}&paper=${paper}&accent=${accent}&${where}`;
    }

    function toQuery(coords: string): string {
        const [lat, lon] = coords.split(",").map(s => Number(s.trim()).toFixed(3));
        return `lat=${lat}&lon=${lon}`;
    }

    function hex(custom: string, fallback: color): string {
        const c = custom.trim().replace(/^#/, "");
        return /^[0-9a-fA-F]{6}$/.test(c) ? c.toLowerCase() : fallback.toString().slice(-6);
    }

    function describe(code: int, text: string): string {
        if (code === 0)
            return text || "no answer";
        try {
            text = JSON.parse(text).error ?? text;
        } catch (e) {}
        return `${code}: ${text}`;
    }

    function refresh(): void {
        debounce.stop();
        retry.stop();

        if (!enabled) {
            generation++;
            status = "";
            error = "";
            return;
        }
        if (!configured || !query) {
            status = "error";
            error = !configured ? "no server or token" : "no place";
            return;
        }

        const key = followsPhone ? `${query}&_t=${bucket}` : query;
        const file = `${dir}/${Qt.md5(key)}.png`;

        if (client.exists(file)) {
            generation++;
            path = file;
            status = "";
            error = "";
            return;
        }

        tries = 0;
        status = "loading";
        download(`${server}/wallpaper?${query}`, file, ++generation);
    }

    function download(url: string, file: string, gen: int): void {
        client.download(url, file, (code, text) => {
            if (gen !== root.generation)
                return;

            if (code === 200) {
                root.path = file;
                root.status = "";
                root.error = "";
                client.prune(root.dir, 48);
            } else if (code === 202 && root.tries++ < 5) {
                // Still drawing: the request waited two and a half minutes, the next one finds it done
                root.status = "drawing";
                root.download(url, file, gen);
            } else {
                root.status = "error";
                root.error = root.describe(code, text);
                console.warn(lc, `No map wallpaper: ${root.error}`);
                retry.restart();
            }
        });
    }

    function loadPlaces(): void {
        if (!configured)
            return;

        client.request("GET", `${server}/places`, "", (code, text) => {
            if (code !== 200) {
                console.warn(lc, `Unable to get the places: ${root.describe(code, text)}`);
                return;
            }
            try {
                root.places = JSON.parse(text);
            } catch (e) {
                console.warn(lc, `Unable to parse the places: ${e}`);
            }
        });
    }

    // The list is shared with the phone, so a change goes up as one place, set or forgotten, and the server
    // answers with the list as it is now. Sending the whole list would drop what the phone saved meanwhile;
    // that is only done for a server too old to take one place (404/405), from a list read just before.
    function change(path: string, body: string, edit: var): void {
        if (!configured)
            return;

        client.request("POST", `${server}${path}`, body, (code, text) => {
            if (code === 200) {
                try {
                    root.places = JSON.parse(text);
                } catch (e) {
                    root.loadPlaces();
                }
            } else if (code === 404 || code === 405) {
                root.replacePlaces(edit);
            } else {
                console.warn(lc, `Unable to save the place: ${root.describe(code, text)}`);
            }
        });
    }

    function replacePlaces(edit: var): void {
        client.request("GET", `${server}/places`, "", (code, text) => {
            let list;
            try {
                list = edit(code === 200 ? JSON.parse(text) : root.places);
            } catch (e) {
                console.warn(lc, `Unable to save the places: ${e}`);
                return;
            }

            client.request("PUT", `${server}/places`, JSON.stringify(list), (putCode, putText) => {
                if (putCode === 200)
                    root.places = list;
                else
                    console.warn(lc, `Unable to save the places: ${root.describe(putCode, putText)}`);
            });
        });
    }

    function setPlace(place: var): void {
        change("/places/set", JSON.stringify(place), list => {
            const at = list.findIndex(p => p.n === place.n);
            return at === -1 ? [...list, place] : list.map((p, i) => i === at ? place : p);
        });
    }

    // Saves "lat,lon" (this device's place when empty) under a name; false when there is nothing to save
    function savePlace(name: string, coords: string): bool {
        name = name.trim();
        const at = coords || Location.coords || Weather.loc;
        if (!name || !at || at.indexOf(",") === -1)
            return false;

        const [la, lo] = at.split(",").map(s => Number(s.trim()));
        if (!Number.isFinite(la) || !Number.isFinite(lo))
            return false;

        setPlace({
            n: name,
            la: la,
            lo: lo
        });
        return true;
    }

    function removePlace(name: string): void {
        change(`/places/del?n=${encodeURIComponent(name)}`, "", list => list.filter(p => p.n !== name));
    }

    // An anchor holds the phone's map on itself within a couple of kilometres
    function setAnchor(name: string, on: bool): void {
        const place = places.find(p => p.n === name);
        if (!place)
            return;

        const copy = Object.assign({}, place);
        if (on)
            copy.anchor = true;
        else
            delete copy.anchor;
        setPlace(copy);
    }

    onQueryChanged: debounce.restart()
    onBucketChanged: {
        if (followsPhone)
            debounce.restart();
    }
    onConfiguredChanged: {
        debounce.restart();
        loadPlaces();
    }

    MapServer {
        id: client

        token: root.envToken
    }

    // The colours animate and settings come in bursts: one request once they've settled
    Timer {
        id: debounce

        interval: 1500
        onTriggered: root.refresh()
    }

    Timer {
        id: retry

        interval: 300000
        onTriggered: root.refresh()
    }

    Timer {
        interval: 60000
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.hourNow = new Date().getHours();
            root.bucket = Math.floor(Date.now() / (Math.max(1, GlobalConfig.services.locationInterval) * 60000));
        }
    }

    FileView {
        path: `${Paths.home}/.config/manga-isomap/server.env`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            // As `printf %q` wrote them: bare words, at most quoted or with escaped characters
            const read = name => {
                const m = text().match(new RegExp(`^\\s*${name}=(.*)$`, "m"));
                return m ? m[1].trim().replace(/^(['"])(.*)\1$/, "$2").replace(/\\(.)/g, "$1") : "";
            };
            root.envServer = read("SERVER");
            root.envToken = read("TOKEN");
        }
        onLoadFailed: {
            root.envServer = "";
            root.envToken = "";
        }
    }

    IpcHandler {
        function refresh(): void {
            root.refresh();
        }

        function toggle(): void {
            root.cfg.enabled = !root.cfg.enabled;
        }

        function status(): string {
            return root.status ? `${root.status} ${root.error}`.trim() : root.path;
        }

        target: "mapWallpaper"
    }

    LoggingCategory {
        id: lc

        name: "caelestia.qml.services.mapwallpaper"
        defaultLogLevel: LoggingCategory.Info
    }
}
