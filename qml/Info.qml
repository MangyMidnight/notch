// Everything the notch shows: the song, weather, load, batteries, and the saved choices.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower

Singleton {
    id: info

    // ---- choices, kept in ~/.local/state/notch/settings.json
    property alias style: saved.style // the shape: graphite, outline, bare, progress, island
    property alias colour: saved.colour // system, album or custom
    property alias custom: saved.custom // the custom colour, "#rrggbb"
    property alias show: saved.show
    property alias hide: saved.hide // what the open notch leaves out; see `openKeys`
    property alias size: saved.size // of the closed notch: small, medium or large
    property alias pinned: saved.pinned // the lock: opens on a click only, not on hover
    property alias onTop: saved.onTop // closed, too, it stays above every window, full-screen games too
    // Where it was dragged to. `edge` is its top, or its bottom when `up` (it then opens
    // upwards). `centre` -1 is the middle; `monitor` is "x,y", empty for the main one.
    readonly property var place: {
        const p = saved.position.split(" ");
        const ok = p.length === 4 && isFinite(p[1]) && isFinite(p[2]);
        return ok ? { monitor: p[0], centre: Number(p[1]), edge: Number(p[2]), up: p[3] === "up" }
                  : { monitor: "", centre: -1, edge: 0, up: false };
    }
    // One value on purpose: as separate ones, some were lost when several changed at once.
    function setPlace(monitor, centre, edge, up) { saved.position = [monitor, centre, edge, up ? "up" : "down"].join(" "); }
    readonly property real scale: ({ small: 1, medium: 1.35, large: 1.75 })[size] ?? 1
    readonly property var styles: ["graphite", "outline", "bare", "progress", "island"]
    // A style's name, a colour's (system, album, custom) or a colour itself ("#rrggbb").
    // The old one-word themes work too: "album" is graphite in the cover's colour.
    function pick(name) {
        name = String(name).trim().toLowerCase();
        if (/^#[0-9a-f]{6}$/.test(name)) { saved.custom = name; saved.colour = "custom"; }
        else if (name === "system" || name === "album" || name === "custom") saved.colour = name;
        else if (styles.includes(name)) saved.style = name;
    }
    // What the closed notch shows: "time", "date", "weather", "cpu", "gpu", "progress", and each
    // battery by its key ("battery:" and its model). "batteries" is every battery, as it was before
    // they could be chosen one by one; choosing one turns it into the batteries it stood for.
    function shows(id) {
        return show.includes(id) || (id.startsWith("battery:") && show.includes("batteries"));
    }
    function toggle(id) {
        let list = saved.show;
        if (id.startsWith("battery:") && list.includes("batteries"))
            list = [...list.filter(x => x !== "batteries"), ...batteries.map(b => b.key)];
        saved.show = list.includes(id) ? list.filter(x => x !== id) : [...list, id];
    }
    // What the open notch shows below the song, in its order: everything not hidden. Hidden is
    // saved rather than shown, so a new battery, or an item added later, shows by itself.
    // As one string, so it only changes when an item or a device comes or goes.
    readonly property string openKeys: ["weather", "highlow", "rain", "cpu", "gpu", "memory"]
        .concat(batteries.map(b => b.key), ["date"]).join("\n")
    function showsOpen(id) { return !hide.includes(id); }
    function toggleOpen(id) { saved.hide = hide.includes(id) ? hide.filter(x => x !== id) : [...hide, id]; }
    FileView {
        id: settingsFile
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/notch/settings.json"
        blockLoading: true
        printErrors: false
        // Saved a moment later, so changes made together are written once: a second write
        // while one is under way is dropped, losing what it had.
        onAdapterUpdated: saveSoon.restart()
        onLoaded: info.upgrade()
        onLoadFailed: info.upgrade() // no file yet: the defaults
        JsonAdapter {
            id: saved
            property string theme: "" // before style and colour were apart; read once, below
            property string style: ""
            property string colour: "system"
            property string custom: "#b763cb"
            property list<string> show: ["weather"]
            property list<string> hide: []
            property string size: "small"
            property bool pinned: false
            property bool onTop: false
            property string position: ""
        }
    }
    Timer { id: saveSoon; interval: 50; onTriggered: settingsFile.writeAdapter() }
    // Old settings, brought up to date once the file has been read (not on start: it may not be read yet).
    function upgrade() {
        // One theme used to be both: "album" and "island" took the cover's colour.
        if (!saved.style) {
            const old = saved.theme;
            saved.colour = old === "album" || old === "island" ? "album" : "system";
            saved.style = styles.includes(old) ? old : "graphite";
        }
        // "headset" and "mouse" were the choices before every battery was shown.
        if (saved.show.some(x => x === "headset" || x === "mouse"))
            saved.show = [...saved.show.filter(x => x !== "headset" && x !== "mouse"), "batteries"];
        // "temps" was the CPU and the GPU together.
        if (saved.show.includes("temps"))
            saved.show = [...saved.show.filter(x => x !== "temps"), "cpu", "gpu"];
    }

    // ---- song
    // NOTCH_PLAYER: follow only this player, by part of its MPRIS name, such as spotify or mpv.
    // Unset: whichever music is playing, staying with the last player while all are paused.
    readonly property string wanted: (Quickshell.env("NOTCH_PLAYER") || "").toLowerCase()
    // Chosen by a timer, not a binding: reading players' states inside one makes it loop.
    property var player: null
    property string last: "" // the player followed last, by its D-Bus name
    // Browsers play videos too: one counts only while its tab plays music, which sites such as
    // YouTube Music and Spotify's web player tell by giving the track an album.
    readonly property var browsers: ["chrom", "firefox", "brave", "vivaldi", "edge", "opera", "librewolf",
        "zen", "floorp", "waterfox", "epiphany", "falkon", "qutebrowser", "browser-integration"]
    // Image viewers announce their slideshows as players: a picture or clip is never a song.
    readonly property var viewers: ["gwenview", "eog", "loupe", "shotwell", "nomacs", "qimgv"]
    function isMusic(p) {
        const name = (p.dbusName + " " + p.identity).toLowerCase();
        if (viewers.some(v => name.includes(v))) return false;
        // Plasma's browser integration fills in the site's address as the album of any video.
        return !browsers.some(b => name.includes(b)) || (!!p.trackAlbum && !/^[a-z]+:\/\//i.test(p.trackAlbum));
    }
    // Playing, then paused, then stopped with a track, then nothing to show.
    function rank(p) {
        return p.isPlaying ? 3 : p.playbackState === MprisPlaybackState.Paused ? 2 : p.trackTitle ? 1 : 0;
    }
    function choose() {
        const all = Mpris.players.values.filter(p => !p.dbusName.includes("playerctld") && (wanted || isMusic(p))); // playerctld: a copy of another
        let next;
        if (wanted) {
            next = all.find(p => p.dbusName.toLowerCase().includes(wanted)) ?? null;
        } else {
            // The best ranked; on a tie, the one followed last, so pausing doesn't switch players.
            next = null;
            for (const p of all)
                if (!next || rank(p) > rank(next) || (rank(p) === rank(next) && p.dbusName === last)) next = p;
        }
        if (next !== player) player = next;
        if (next) last = next.dbusName;
    }
    Timer { interval: 400; running: true; repeat: true; triggeredOnStart: true; onTriggered: info.choose() }
    // For "Open …" while it is closed: only a player that was asked for by name can be started.
    readonly property string playerName: !wanted ? "" : wanted === "spotify" ? "Spotify" : wanted[0].toUpperCase() + wanted.slice(1)
    // Not the playback state: Spotify never announces it when it opens paused, so it would stay "stopped".
    readonly property bool hasSong: !!player && !!player.trackTitle
    readonly property bool playing: hasSong && player.isPlaying
    readonly property string title: hasSong ? player.trackTitle : ""
    readonly property string artist: hasSong ? player.trackArtist : ""
    readonly property real length: hasSong && player.lengthSupported ? player.length : 0
    readonly property real progress: length > 0 ? Math.min(1, player.position / length) : 0
    Timer {
        running: info.playing
        interval: 1000
        repeat: true
        onTriggered: info.player.positionChanged()
    }
    function clock(s) {
        s = Math.max(0, Math.floor(s));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // ---- the player's own volume, 0 to 1
    readonly property bool hasVolume: hasSong && player.canControl && player.volumeSupported
    property real asked: -1 // what was just chosen, shown until the player has caught up
    property real unmuted: 0.5 // what to go back to
    readonly property real volume: asked >= 0 ? asked : hasVolume ? Math.max(0, Math.min(1, player.volume)) : 0
    readonly property bool muted: volume < 0.005
    function setVolume(v) {
        if (!hasVolume) return;
        asked = Math.max(0, Math.min(1, v));
        player.volume = asked;
        caughtUp.restart();
    }
    function toggleMute() {
        if (muted) return setVolume(unmuted);
        unmuted = volume;
        setVolume(0);
    }
    Timer { id: caughtUp; interval: 500; onTriggered: info.asked = -1 }

    // ---- cover and its colour
    property string cover: ""
    readonly property string coverUrl: hasSong ? player.trackArtUrl : ""
    onCoverUrlChanged: {
        art.running = false;
        if (coverUrl) {
            art.command = ["notch-art", coverUrl];
            art.running = true;
        } else cover = "";
    }
    Process {
        id: art
        stdout: StdioCollector { onStreamFinished: info.cover = text.trim() ? "file://" + text.trim() : "" }
    }
    ColorQuantizer {
        id: colours
        source: info.cover
        depth: 3
        rescaleSize: 64
    }
    // The most colourful one; hslSaturation alone would favour near-black and near-white.
    readonly property color tint: {
        let best = Qt.color("#5a5a5a"), score = 0.12;
        for (const c of info.cover ? colours.colors : []) {
            const chroma = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b);
            if (chroma > score) {
                score = chroma;
                best = c;
            }
        }
        return best;
    }
    function shade(lightness, most) {
        return Qt.hsla(Math.max(0, tint.hslHue), Math.min(most, tint.hslSaturation), lightness, 1);
    }

    // ---- the desktop's own colours, for the "system" colour
    // KDE keeps its colour scheme in kdeglobals, watched so a change shows straight away.
    // Without it, GNOME's accent (47 and later) is asked for by name. Null: nothing found.
    property var desk: null
    FileView {
        id: kdeglobals
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/kdeglobals"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: info.desk = info.readKde(text())
        onLoadFailed: gnome.running = true
    }
    function readKde(text) {
        const ini = {};
        let section = "";
        for (const raw of text.split("\n")) {
            const line = raw.trim();
            if (line.startsWith("[")) section = line.slice(1, line.indexOf("]"));
            else if (line.includes("=")) {
                const at = line.indexOf("=");
                if (!ini[section]) ini[section] = {};
                ini[section][line.slice(0, at).trim()] = line.slice(at + 1).trim();
            }
        }
        const rgb = (sec, key) => {
            const v = (ini[sec]?.[key] ?? "").split(",").map(Number);
            return v.length >= 3 && v.slice(0, 3).every(n => n >= 0 && n <= 255) ? Qt.rgba(v[0] / 255, v[1] / 255, v[2] / 255, 1) : null;
        };
        // DecorationFocus is the accent as KDE draws it on dark views: lighter, easier to read.
        const deep = rgb("General", "AccentColor") ?? rgb("Colors:Selection", "BackgroundNormal");
        const accent = rgb("Colors:View", "DecorationFocus") ?? deep;
        if (!accent) return null;
        return { accent: accent, deep: deep ?? accent, back: rgb("Colors:Window", "BackgroundNormal"), text: rgb("Colors:Window", "ForegroundNormal"),
                 soft: rgb("Colors:Window", "ForegroundInactive") };
    }
    // libadwaita's accents, by the names GNOME stores.
    readonly property var gnomeAccents: ({ blue: "#3584e4", teal: "#2190a4", green: "#3a944a", yellow: "#c88800",
        orange: "#ed5b00", red: "#e62d42", pink: "#d56199", purple: "#9141ac", slate: "#6f8396" })
    Process {
        id: gnome
        command: ["gsettings", "get", "org.gnome.desktop.interface", "accent-color"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = info.gnomeAccents[text.trim().replace(/'/g, "")];
                if (c) info.desk = { accent: Qt.lighter(c, 1.25), deep: Qt.color(c), back: null, text: null, soft: null };
            }
        }
    }
    // GNOME has nothing to watch, so it is asked again now and then while that colour is in use.
    Timer {
        running: info.colour === "system" && !kdeglobals.loaded
        interval: 30000
        repeat: true
        onTriggered: gnome.running = true
    }

    // Bars: the sound playing, seven bands from low notes to high, from notch-bars (cava).
    // Each band is measured between its own usual level and its loudest of the last few seconds,
    // so a steady bass line doesn't pin its bar, the treble moves as much as the bass, and quiet
    // songs as much as loud ones. Without cava they move at random.
    property var bars: [0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2]
    property bool hearing: true // false once notch-bars could not start: no cava
    property bool heard: false // a frame came since notch-bars last started
    property var peaks: [0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2]
    property var floors: [0, 0, 0, 0, 0, 0, 0]
    function hear(line) {
        const v = line.split(";").filter(x => x !== "").map(Number);
        if (v.length < 7) return;
        heard = true;
        const out = [];
        for (let i = 0; i < 7; i++) {
            const x = v[i] / 100;
            // the usual level drops at once and rises slowly; a loud moment fades in a few seconds
            floors[i] = x < floors[i] ? x : floors[i] + (x - floors[i]) * 0.015;
            peaks[i] = Math.max(x, floors[i] + (peaks[i] - floors[i]) * 0.985);
            const n = (x - floors[i]) / Math.max(peaks[i] - floors[i], 0.1); // 0.1: near-silence stays calm
            out.push(0.12 + 0.88 * Math.pow(Math.max(0, Math.min(1, n)), 0.9));
        }
        bars = out;
    }
    Process {
        // NOTCH_BARS: another command giving the same lines; the GIFs' recorder makes up a beat with it.
        command: (Quickshell.env("NOTCH_BARS") || "notch-bars").split(" ")
        running: info.playing && info.hearing
        onRunningChanged: if (running) info.heard = false
        stdout: SplitParser { onRead: line => info.hear(line) }
        // Ended by itself before a single frame: cava is missing or cannot listen.
        onExited: if (!info.heard && info.playing) info.hearing = false
    }
    Timer {
        running: info.playing && !info.hearing
        interval: 110
        repeat: true
        onTriggered: info.bars = info.bars.map(v => v * 0.45 + (0.2 + Math.random() * 0.8) * 0.55)
    }
    onPlayingChanged: if (!playing) bars = bars.map(() => 0.2)

    // ---- weather
    property var weather: null
    property real weatherAt: 0 // when it was fetched, in ms
    property real weatherDue: 0 // when to fetch it next; Infinity when no place is set
    Process {
        id: weatherRun
        command: ["notch-weather"]
        environment: ({ NOTCH_UNITS: info.units })
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    info.weather = JSON.parse(text);
                    info.weatherAt = Date.now();
                } catch (e) {}
            }
        }
        // Every 15 minutes, as often as Open-Meteo renews it. A minute after a failure. Never
        // again when no place is set (exit 3): that needs a restart anyway.
        onExited: code => info.weatherDue = code === 3 ? Infinity : Date.now() + (code === 0 ? 15 : 1) * 60000
    }
    // Checked against the clock, not counted down: timers stop while the computer sleeps, so a
    // 15-minute timer could leave hours-old weather after waking. This way it is fetched within
    // 20 seconds of waking. Weather that couldn't be renewed for two hours is no longer shown.
    Timer {
        interval: 20000
        running: true
        repeat: true
        onTriggered: {
            const t = Date.now();
            if (!weatherRun.running && t >= info.weatherDue) weatherRun.running = true;
            if (info.weather && t - info.weatherAt > 7200000) info.weather = null;
        }
    }
    readonly property string weatherIcon: {
        if (!weather) return "cloud_off";
        const c = weather.code;
        if (c <= 1) return weather.day ? "sunny" : "clear_night";
        if (c === 2) return weather.day ? "partly_cloudy_day" : "partly_cloudy_night";
        if (c === 45 || c === 48) return "foggy";
        if ([71, 73, 75, 77, 85, 86].includes(c)) return "weather_snowy";
        if (c >= 95) return "thunderstorm";
        return c >= 51 ? "rainy" : "cloud";
    }
    readonly property string weatherWord: ({ sunny: "Clear", clear_night: "Clear", partly_cloudy_day: "Partly cloudy",
        partly_cloudy_night: "Partly cloudy", foggy: "Fog", weather_snowy: "Snow", thunderstorm: "Thunderstorm",
        rainy: "Rain", cloud: "Cloudy", cloud_off: "No weather" })[weatherIcon]
    // A weather temperature in the weather's unit; it may have been fetched in the other one.
    function degrees(v) {
        if (v === undefined || v === null) return "–";
        const from = weather?.unit ?? units;
        if (from !== units) v = units === "fahrenheit" ? v * 9 / 5 + 32 : (v - 32) * 5 / 9;
        return Math.round(v) + "°";
    }

    // ---- load: only read while something shows it
    property bool open: false
    property var load: ["-", "-", "-", "-", "-"] // CPU %, CPU °C, memory %, GPU %, GPU °C
    Process {
        command: ["notch-stats"]
        running: info.open || info.show.includes("cpu") || info.show.includes("gpu") || info.load[0] === "-" // once at the start, so opening has numbers
        stdout: SplitParser { onRead: line => info.load = line.trim().split(/\s+/) }
    }
    function unit(i, u) { return load[i] === undefined || load[i] === "-" ? "–" : load[i] + u; }
    // The CPU's or GPU's temperature (load[1] or load[4]), always in °C, as hardware is.
    // `long` adds the C, for where it stands alone.
    function heat(i, long) {
        const v = Number(load[i]);
        if (load[i] === undefined || load[i] === "-" || isNaN(v)) return "–";
        return Math.round(v) + (long ? "°C" : "°");
    }

    // ---- batteries
    // Every battery UPower knows: mice, keyboards, controllers, headsets, phones, the laptop's own.
    // Many devices report a wrong or no type, so the driver's name is a second hint, and
    // NOTCH_HEADSET / NOTCH_MOUSE name one (part of its model, as `upower -d` shows it).
    readonly property var kinds: ({
        headset: { icon: "headphones", name: "Headset" }, mouse: { icon: "mouse", name: "Mouse" },
        keyboard: { icon: "keyboard", name: "Keyboard" }, controller: { icon: "sports_esports", name: "Controller" },
        speaker: { icon: "speaker", name: "Speaker" }, phone: { icon: "smartphone", name: "Phone" },
        tablet: { icon: "tablet", name: "Tablet" }, pen: { icon: "stylus", name: "Pen" },
        touchpad: { icon: "touchpad_mouse", name: "Touchpad" }, watch: { icon: "watch", name: "Watch" },
        remote: { icon: "settings_remote", name: "Remote" }, camera: { icon: "photo_camera", name: "Camera" },
        laptop: { icon: "battery_full", name: "Battery" }, other: { icon: "battery_full", name: "" }
    })
    function kindOf(d) {
        const named = n => n && d.model?.includes(n);
        if (named(Quickshell.env("NOTCH_HEADSET"))) return "headset";
        if (named(Quickshell.env("NOTCH_MOUSE"))) return "mouse";
        if (d.isLaptopBattery) return "laptop";
        const T = UPowerDeviceType;
        const byType = new Map([[T.Headset, "headset"], [T.Headphones, "headset"], [T.OtherAudio, "headset"],
            [T.Mouse, "mouse"], [T.Keyboard, "keyboard"], [T.GamingInput, "controller"], [T.Speakers, "speaker"],
            [T.Phone, "phone"], [T.Tablet, "tablet"], [T.Pen, "pen"], [T.Touchpad, "touchpad"],
            [T.Wearable, "watch"], [T.RemoteControl, "remote"], [T.Camera, "camera"]]);
        if (byType.has(d.type)) return byType.get(d.type);
        const path = (d.nativePath ?? "").toLowerCase();
        for (const [word, kind] of [["headset", "headset"], ["headphone", "headset"], ["mouse", "mouse"],
                ["keyboard", "keyboard"], ["controller", "controller"], ["gamepad", "controller"], ["joy", "controller"]])
            if (path.includes(word)) return kind;
        return "other";
    }
    readonly property var batteries: {
        const T = UPowerDeviceType;
        const list = UPower.devices.values
            .filter(d => d.ready && d.isPresent && d.percentage > 0 && d.nativePath
                && ![T.LinePower, T.Computer, T.Monitor, T.Ups].includes(d.type))
            .map(d => {
                const kind = kindOf(d);
                return { kind: kind, icon: kinds[kind].icon, name: kinds[kind].name || d.model || "Battery", model: d.model,
                         key: "battery:" + (d.model || kinds[kind].name || d.nativePath),
                         percent: Math.round(d.percentage * 100), charging: d.state === UPowerDeviceState.Charging };
            });
        // Two of a kind are told apart by their model.
        for (const b of list) if (b.model && list.filter(o => o.name === b.name).length > 1) b.name = b.model;
        const order = Object.keys(kinds);
        return list.sort((a, b) => order.indexOf(a.kind) - order.indexOf(b.kind) || a.name.localeCompare(b.name));
    }
    function low(b) { return !!b && !b.charging && b.percent <= 15; }

    // NOTCH_FONT: the font of all text. Unset, the desktop's own.
    readonly property string font: Quickshell.env("NOTCH_FONT") || Qt.application.font.family

    SystemClock { id: time; precision: SystemClock.Minutes }
    readonly property date now: time.date

    // ---- time, date and units as the system's locale writes them (LANG, LC_TIME, LC_MEASUREMENT)
    readonly property var locale: Qt.locale()
    // The locale's long date without its year: "Tuesday, December 15", "Dienstag, 15. Dezember",
    // "martes, 15 de diciembre". Then with short names, then without the weekday.
    function trimmed(f) { return f.replace(/^[\s,.\/-]+|[\s,.\/-]+$/g, ""); }
    readonly property string longDateFormat: trimmed(locale.dateFormat(Locale.LongFormat)
        .replace(/(\s*'[^']*')?[\s,.\/-]*y+[年년]?(\s*'[^']*'\.?)?/, ""))
    readonly property string shortDateFormat: longDateFormat.replace("dddd", "ddd").replace("MMMM", "MMM")
    readonly property string dayMonthFormat: trimmed(shortDateFormat.replace(/ddd[\s,]*/, ""))
    readonly property string timeText: now.toLocaleTimeString(locale, Locale.ShortFormat) // 3:40 PM, 15:40
    readonly property string longDate: locale.toString(now, longDateFormat) // Tuesday, December 15
    readonly property string shortDate: locale.toString(now, shortDateFormat) // Tue, Dec 15
    readonly property string dayMonth: locale.toString(now, dayMonthFormat) // Dec 15
    readonly property string weekday: locale.toString(now, "dddd") // Tuesday
    // The weather's unit: NOTCH_UNITS (the NixOS units option) if set, else the locale's
    // (LC_MEASUREMENT): Fahrenheit in the US, Celsius elsewhere. CPU and GPU stay in °C.
    readonly property string units: {
        const u = (Quickshell.env("NOTCH_UNITS") || "").toLowerCase();
        if (u) return /^(f|imperial)/.test(u) ? "fahrenheit" : "celsius";
        return locale.measurementSystem === Locale.ImperialUSSystem ? "fahrenheit" : "celsius";
    }
    readonly property bool fahrenheit: units === "fahrenheit"
    // A new unit: fetch the weather again at the next check (shown converted until then).
    onUnitsChanged: if (isFinite(weatherDue)) weatherDue = 0

    // ---- the open notch's items below the song, by key (see `openKeys`): an icon, a value and
    // what it is
    function fact(key) {
        const b = key.startsWith("battery:") ? batteries.find(x => x.key === key) ?? null : null;
        if (b) return { icon: b.icon, head: b.percent + "%", note: b.charging ? b.name + ", charging" : b.name, warn: low(b) };
        switch (key) {
        case "weather": return { icon: weatherIcon, head: degrees(weather?.temp), note: weatherWord };
        case "highlow": return { icon: "device_thermostat", head: degrees(weather?.high) + " / " + degrees(weather?.low), note: "High / low" };
        case "rain": return { icon: "water_drop", head: weather ? (weather.rain ?? 0) + "%" : "–", note: "Rain today" };
        case "cpu": return { icon: "memory", head: heat(1, true), note: "CPU " + unit(0, "%") };
        case "gpu": return { icon: "developer_board", head: heat(4, true), note: "GPU " + unit(3, "%") };
        case "memory": return { icon: "storage", head: unit(2, "%"), note: "Memory" };
        case "date": return { icon: "calendar_today", head: dayMonth, note: weekday };
        }
        return { icon: "help", head: "–", note: "" };
    }

    // ---- small items beside the song. A nearly empty battery always shows.
    readonly property var chips: {
        const out = [];
        const date = { icon: "calendar_today", text: shortDate };
        if (show.includes("time")) out.push({ icon: "schedule", text: timeText });
        if (show.includes("date")) out.push(date);
        if (show.includes("weather") && weather) out.push({ icon: weatherIcon, text: degrees(weather.temp) });
        if (show.includes("cpu")) out.push({ icon: "memory", text: heat(1, false) });
        if (show.includes("gpu")) out.push({ icon: "developer_board", text: heat(4, false) });
        for (const b of batteries)
            if (shows(b.key) || low(b)) out.push({ icon: b.icon, text: b.percent + "%", warn: low(b) });
        if (!out.length && !hasSong) out.push(date);
        return out;
    }
}
