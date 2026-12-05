pragma Singleton

// NIRI-PORT(F21): the map server's isometric map as the wallpaper (fork-only file). The server (mangamapd from
// amo-launcher-pixel) draws the place in the colour scheme's colours, lit for the hour; this asks for a picture
// of the largest screen's size whenever the place, the hour, the colours or the settings change, keeps the
// pictures in the cache and hands the current one to Wallpapers.
// NIRI-PORT(F23): the address is `server` of the settings; the token is read from `tokenFile` (or the file
// $CAELESTIA_MAP_TOKEN_FILE names), else it is the one typed in the settings (kept in the state directory, never in
// shell.json). Both fall back to ~/.config/manga-isomap/server.env (SERVER=, TOKEN=), the file of the map's scripts.
// NIRI-PORT(F27): with `day` the map is as wide as today went. The server keeps the day's fixes of the phone's
// tracker, and of this device (told where it is with each question), and says which map shows them all (`/day`);
// that map is asked for as any other, and what goes with it says where the day's trail runs in it.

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
    readonly property string tokenFileSetting: cfg.tokenFile.trim() || Quickshell.env("CAELESTIA_MAP_TOKEN_FILE") || ""
    readonly property string tokenFile: tokenFileSetting ? Paths.absolutePath(tokenFileSetting) : ""
    readonly property string savedTokenPath: `${Paths.state}/mapwallpaper/token`
    property string fileToken
    property string savedToken
    readonly property string token: fileToken || savedToken || envToken
    // Where the token in use comes from: "file", "saved", "env" or ""
    readonly property string tokenSource: fileToken ? "file" : savedToken ? "saved" : envToken ? "env" : ""
    readonly property bool tokenFileUnread: tokenFile !== "" && fileToken === ""
    // What stops it from asking the server: "server", "token", "tokenFile" or ""
    readonly property string missing: server === "" ? "server" : token !== "" ? "" : tokenFileUnread ? "tokenFile" : "token"
    readonly property bool configured: missing === ""

    // The picture shown, "" until the first one has arrived
    property string path
    readonly property bool active: enabled && path !== ""
    // "", "loading", "drawing" (the server hasn't drawn the place yet) or "error"
    property string status
    property string error
    // The places saved on the server, shared with the phone: [{n, la, lo, anchor, r}]
    property list<var> places

    // NIRI-PORT(F22): what the shell draws under and over the picture. The server says what goes with a picture
    // (`/wallpaper?…&info=1`, kept next to it as .json): whether the sea is cut out of it and where the shore runs
    // (sixteen stretches, "ax ay bx by" as fractions), whether ink and paper changed places for the night, and
    // whether the picture is dark. A server too old to say leaves the sea a flat fill.
    readonly property var anim: cfg.animation
    property size pictureSize: Qt.size(1920, 1080)
    property string shownQuery
    property string infoAsked
    property bool sea
    property list<real> coast
    property bool swap
    property bool dark
    property bool hasPin
    property point pin: Qt.point(0.5, 0.5)
    // NIRI-PORT(F27): the day's trails in the picture, a line of [x, y] fractions for each device that moved
    property list<var> trail
    // The server has no /day: too old for the mode
    property bool dayUnsupported
    // The map the day is shown on, 1 (closest) to 7, and how far apart the day's ends are; 0 when not known
    property int dayZoom
    property real dayKm
    // The day is this device's and the phone's, so the mode is for a map of where one of them is
    readonly property bool dayWanted: enabled && cfg.day && (placeName === "" || followsPhone)
    readonly property bool dayMode: dayWanted && !dayUnsupported
    // This device's name on the server: its day is kept under it
    readonly property string ownName: SysInfo.hostname.replace(/[^A-Za-z0-9_-]/g, "").slice(0, 32)
    readonly property string dayDevices: followsPhone || !ownName || ownName === "phone" ? "phone" : `phone,${ownName}`
    readonly property color inkColour: `#${hex(cfg.ink, Colours.palette.m3onSurface)}`
    readonly property color paperColour: `#${hex(cfg.paper, Colours.palette.m3surface)}`
    // The picture's own two colours, and the same two by tone
    readonly property color skyInk: swap ? paperColour : inkColour
    readonly property color skyPaper: swap ? inkColour : paperColour
    readonly property color skyLight: dark ? skyInk : skyPaper
    readonly property color skyDark: dark ? skyPaper : skyInk

    // The weather, by Open-Meteo's WMO code, as the phone's page reads it
    readonly property int weatherCode: Weather.cc?.weatherCode ?? -1
    // km/h, and where it blows to, degrees
    readonly property real wind: Weather.cc?.windSpeed ?? 0
    readonly property real windTo: (Weather.cc?.windDir ?? 0) + 180
    // 1 drizzle, 2 a light shower, 3 light rain, 4 moderate, 5 heavy, 6 a downpour or a thunderstorm
    readonly property int rainLevel: ({
            51: 1,
            53: 1,
            55: 1,
            56: 1,
            57: 1,
            80: 2,
            61: 3,
            66: 3,
            63: 4,
            81: 4,
            65: 5,
            67: 5,
            82: 6,
            95: 6,
            96: 6,
            99: 6
        })[weatherCode] ?? 0
    // 1 light, 2 heavy
    readonly property int snowLevel: [71, 77, 85].includes(weatherCode) ? 1 : [73, 75, 86].includes(weatherCode) ? 2 : 0
    readonly property bool pouring: [63, 65, 67, 81, 82, 95, 96, 99].includes(weatherCode)
    readonly property bool thundering: [95, 96, 99].includes(weatherCode)
    readonly property bool foggy: weatherCode === 45 || weatherCode === 48
    // How much of the sky: none when clear, some when partly cloudy, most of it otherwise
    readonly property real cloudCover: weatherCode <= 0 ? 0 : weatherCode <= 2 ? 0.15 : 0.8
    // Speed lines only in a wind that bends trees
    readonly property bool windy: wind >= 35
    // How fast clouds and fog cross the map: all but still in a light air, fast in a gale
    readonly property real driftSpeed: wind < 2 ? 0 : Math.min(24, 14 * Math.pow(wind / 40, 1.7))
    readonly property int seed: Math.floor(Date.now() / 21600000) % 89

    // Standing still to save power: the power-switch profile is the one set in `pauseProfile` or a thriftier one
    readonly property bool paused: {
        const names = PowerSwitch.profiles.map(p => p.name);
        const limit = names.indexOf(anim.pauseProfile);
        const now = names.indexOf(PowerSwitch.current);
        return limit >= 0 && now >= 0 && now <= limit;
    }
    readonly property bool moving: anim.enabled && !paused
    // What is drawn. Paused, the sea, the clouds and the fog stand; what only makes sense moving is not drawn.
    readonly property bool seaFx: anim.enabled && anim.sea && sea
    readonly property real fxClouds: anim.enabled && anim.clouds ? cloudCover : 0
    readonly property bool fxFog: anim.enabled && anim.fog && foggy
    readonly property int fxRain: moving && anim.rain ? rainLevel : 0
    readonly property int fxSnow: moving && anim.snow ? snowLevel : 0
    readonly property int fxGusts: moving && anim.wind && windy ? (wind >= 50 ? 5 : 3) : 0
    readonly property bool fxThunder: moving && anim.thunder && thundering
    readonly property bool skyVisible: fxClouds > 0 || fxFog || fxRain > 0 || fxSnow > 0 || fxGusts > 0 || fxThunder
    // Frames a second, only while something moves: rain and thunder on threes like a cheap anime, light rain,
    // snow and the sea slower, clouds slower still; none under a clear, calm sky away from the sea
    readonly property int fps: {
        if (!active || !moving)
            return 0;
        let wanted = 0;
        if (fxThunder || fxGusts > 0 || fxRain >= 3)
            wanted = 14;
        else if (fxRain > 0 || fxSnow > 0 || seaFx)
            wanted = 10;
        else if ((fxClouds > 0 || fxFog) && driftSpeed > 0)
            wanted = driftSpeed < 1.5 ? 4 : 8;
        return Math.min(wanted, Math.max(1, anim.fps));
    }
    // Seconds, for everything that moves; starts over every six hours to stay exact
    property real time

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
        return queryFor(Math.max(1, Math.min(3, cfg.zoom)), where);
    }

    // The request for the map of that size around a place ("lat=…&lon=…" or "at=…"), in the look set
    function queryFor(zoom: int, place: string): string {
        const hour = cfg.hour >= 0 && cfg.hour <= 23 ? cfg.hour : hourNow;
        const turn = Math.max(0, Math.min(3, cfg.turn));
        const ink = hex(cfg.ink, Colours.palette.m3onSurface);
        const paper = hex(cfg.paper, Colours.palette.m3surface);
        const accent = hex(cfg.accent, Colours.palette.m3primary);
        return `w=${pixels.width}&h=${pixels.height}&zoom=${zoom}&turn=${turn}&hour=${hour}&ink=${ink}&paper=${paper}&accent=${accent}&${place}`;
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
            error = missing === "server" ? "no server address" : missing === "tokenFile" ? `unable to read the token file ${tokenFile}` : missing ? "no token" : "no place";
            return;
        }

        if (dayMode) {
            askDay();
            return;
        }

        obtain(query, followsPhone ? `${query}&_t=${bucket}` : query);
    }

    // Shows the picture a request gives: the one kept under the key, else the server's
    function obtain(shown: string, key: string): void {
        const file = `${dir}/${Qt.md5(key)}.png`;

        if (client.exists(file)) {
            generation++;
            show(file, shown, pixels);
            status = "";
            error = "";
            return;
        }

        tries = 0;
        status = "loading";
        download(shown, pixels, file, ++generation);
    }

    // NIRI-PORT(F27): asks which map shows the day, then for that map. This device's place goes along and is kept
    // as a point of its own day, unless the map is of where the phone is.
    function askDay(): void {
        const gen = ++generation;
        const zoom = Math.max(1, Math.min(3, cfg.zoom));
        const turn = Math.max(0, Math.min(3, cfg.turn));
        let url = `${server}/day?w=${pixels.width}&h=${pixels.height}&turn=${turn}&zoom=${zoom}&dev=phone`;
        if (!followsPhone) {
            url += `&${here}`;
            // A place of one's own is exact; GeoClue says how sure it is
            if (!Location.place && Location.rounded(3))
                url += `&acc=${Math.round(Location.accuracy)}`;
            if (dayDevices !== "phone")
                url += `&as=${ownName}`;
        }
        if (!path)
            status = "loading";

        client.request("GET", url, "", (code, text) => {
            if (gen !== root.generation)
                return;

            if (code === 404 || code === 405) {
                console.warn(lc, "The map server has no /day: the map stays at its own scale");
                root.dayUnsupported = true;
                root.refresh();
                return;
            }

            let day = null;
            try {
                day = JSON.parse(text);
            } catch (e) {}
            if (code !== 200 || !day || !Number.isFinite(day.lat) || !Number.isFinite(day.lon) || !(day.zoom >= 1)) {
                root.status = "error";
                root.error = root.describe(code, text);
                console.warn(lc, `No map of the day: ${root.error}`);
                tokenFileView.reload();
                retry.restart();
                return;
            }

            root.dayZoom = day.zoom;
            root.dayKm = day.km ?? 0;
            const shown = root.queryFor(day.zoom, `lat=${day.lat.toFixed(4)}&lon=${day.lon.toFixed(4)}`);
            root.obtain(shown, shown);
            // The trail grows on a map that stays: what goes with the picture is asked for anew
            if (root.shownQuery === shown)
                root.fetchInfo(true);
        });
    }

    // NIRI-PORT(F22): the picture, and what the layers under and over it need to know of it
    function show(file: string, shown: string, dims: size): void {
        shownQuery = shown;
        pictureSize = dims;
        path = file;
    }

    function applyInfo(text: string): void {
        let info = null;
        try {
            info = JSON.parse(text);
        } catch (e) {}

        const known = info !== null && typeof info === "object" && typeof info.sea === "boolean";
        sea = known && info.sea && Array.isArray(info.coast) && info.coast.length >= 64;
        coast = sea ? info.coast : [];
        swap = known && info.swap === true;
        // Unknown: by the two colours asked for
        dark = known ? info.dark === true : paperColour.hslLightness < inkColour.hslLightness;
        // NIRI-PORT(F26): where the place is in the picture (fractions), for the mark. A server too old to say
        // (or an answer kept from one) has no "pin": asked again, once a picture.
        const at = known && Array.isArray(info.pin) && info.pin.length === 2 ? info.pin : null;
        hasPin = at !== null && at[0] > 0 && at[0] < 1 && at[1] > 0 && at[1] < 1;
        pin = hasPin ? Qt.point(at[0], at[1]) : Qt.point(0.5, 0.5);
        // NIRI-PORT(F27): the day's trails, when they were asked for
        trail = known && Array.isArray(info.trail) ? info.trail.filter(l => Array.isArray(l) && l.length > 0) : [];
        if (known && !("pin" in info))
            fetchInfo(false);
    }

    function fetchInfo(again: bool): void {
        const file = path;
        if (!configured || !shownQuery || !file || (infoAsked === file && !again))
            return;

        infoAsked = file;
        // NIRI-PORT(F27): a map of the day is asked for by its centre: the mark is for where the device is, and
        // the trails come along
        let extra = "";
        if (dayMode) {
            const at = followsPhone ? "phone" : (Location.rounded(4) || Weather.loc).replace(/\s/g, "");
            extra = `&trail=${dayDevices}${at ? `&mark=${encodeURIComponent(at)}` : ""}`;
        }
        client.request("GET", `${server}/wallpaper?${shownQuery}&info=1${extra}`, "", (code, text) => {
            if (code !== 200 || file !== root.path || text.charAt(0) !== "{")
                return;
            root.applyInfo(text);
            infoView.setText(text);
        });
    }

    function download(shown: string, dims: size, file: string, gen: int): void {
        client.download(`${server}/wallpaper?${shown}`, file, (code, text) => {
            if (gen !== root.generation)
                return;

            if (code === 200) {
                root.show(file, shown, dims);
                root.status = "";
                root.error = "";
                client.prune(root.dir, 48);
            } else if (code === 202 && root.tries++ < 5) {
                // Still drawing: the request waited two and a half minutes, the next one finds it done
                root.status = "drawing";
                root.download(shown, dims, file, gen);
            } else {
                root.status = "error";
                root.error = root.describe(code, text);
                console.warn(lc, `No map wallpaper: ${root.error}`);
                // A secret manager may have put a new file in the old one's place
                tokenFileView.reload();
                retry.restart();
            }
        });
    }

    // The token typed in the settings; empty forgets it
    function saveToken(text: string): bool {
        const ok = client.writeSecret(savedTokenPath, text.trim());
        if (ok)
            savedToken = text.trim();
        else
            console.warn(lc, `Unable to save the token to ${savedTokenPath}`);
        return ok;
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
        if (followsPhone || dayMode)
            debounce.restart();
    }
    onConfiguredChanged: {
        debounce.restart();
        Qt.callLater(loadPlaces);
    }
    onTokenChanged: {
        debounce.restart();
        Qt.callLater(loadPlaces);
    }
    onMissingChanged: debounce.restart()
    onDayModeChanged: {
        if (!dayMode) {
            dayZoom = 0;
            dayKm = 0;
        }
        debounce.restart();
    }
    onDayDevicesChanged: {
        if (dayMode)
            debounce.restart();
    }
    // Another server may know the way
    onServerChanged: dayUnsupported = false

    MapServer {
        id: client

        token: root.token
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

    // NIRI-PORT(F22): what the server said of the picture shown, kept next to it; asked for when it is not there
    FileView {
        id: infoView

        path: root.path ? `${root.path.slice(0, -4)}.json` : ""
        printErrors: false
        onLoaded: root.applyInfo(text())
        onLoadFailed: {
            root.applyInfo("");
            root.fetchInfo(false);
        }
    }

    Timer {
        interval: 1000 / Math.max(1, root.fps)
        running: root.fps > 0
        repeat: true
        onTriggered: root.time = (Date.now() % 21600000) / 1000
    }

    FileView {
        id: tokenFileView

        path: root.tokenFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.fileToken = text().trim()
        onLoadFailed: root.fileToken = ""
        onPathChanged: {
            if (!path)
                root.fileToken = "";
        }
    }

    FileView {
        path: root.savedTokenPath
        printErrors: false
        onLoaded: root.savedToken = text().trim()
        onLoadFailed: root.savedToken = ""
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
