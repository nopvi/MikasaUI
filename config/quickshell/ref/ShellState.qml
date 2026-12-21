pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

QtObject {
    id: root

    property real volume: 0.70
    property real brightness: 0.24
    property bool muted: false

    property bool wifiOn: true
    property bool bluetoothOn: false
    property bool flashlightOn: false
    property real flashlightSavedBrightness: 0.24
    property bool powerSaverOn: false

    property bool dnd: false
    property bool locked: false
    property bool settingsOpen: false
    property int notificationCount: 0
    property string accentName: "blue"
    property string appVersion: "0.2.0-dev"
    property string defaultWallpaperPath: Qt.resolvedUrl("assets/wallpaper.png").toString()
    property string wallpaperPath: defaultWallpaperPath

    property bool recordingActive: false
    property bool recordingPaused: false
    property string recordingFile: ""
    property string recordingAudio: "mute"
    property string recordingArea: "screen"
    property real recordingStartedAt: 0
    property int recordingElapsed: 0
    property string recordAudioMode: "mute"
    property double recordActionAt: 0

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string recordHelper: homeDir + "/.local/bin/qs-record"
    readonly property string screenshotHelper: homeDir + "/.local/bin/qs-screenshot"
    readonly property string settingsHelper: homeDir + "/.local/bin/qs-settings"

    property FileView versionFile: FileView {
        path: Qt.resolvedUrl("VERSION")
        onLoaded: {
            const version = text().trim();
            if (version.length > 0)
                root.appVersion = version;
        }
    }

    readonly property var players: Mpris.players.values
    readonly property var activePlayer: {
        const list = players || [];
        for (let i = 0; i < list.length; ++i) {
            const p = list[i];
            if (p && p.canControl && p.isPlaying)
                return p;
        }
        for (let i = 0; i < list.length; ++i) {
            const p = list[i];
            if (p && p.canControl && String(p.dbusName).toLowerCase().includes("kew"))
                return p;
        }
        for (let i = 0; i < list.length; ++i) {
            if (list[i] && list[i].canControl)
                return list[i];
        }
        return list.length ? list[0] : null;
    }
    readonly property string trackTitle: activePlayer ? activePlayer.trackTitle : ""
    readonly property string trackArtist: activePlayer ? activePlayer.trackArtist : ""
    readonly property string trackAlbum: activePlayer ? activePlayer.trackAlbum : ""
    readonly property string trackArtUrl: activePlayer ? activePlayer.trackArtUrl : ""
    readonly property real trackLength: activePlayer ? activePlayer.length : 0
    readonly property string trackUrl: {
        if (!activePlayer || !activePlayer.metadata)
            return "";
        const url = activePlayer.metadata["xesam:url"];
        return url === undefined || url === null ? "" : String(url);
    }
    readonly property bool playing: activePlayer ? activePlayer.isPlaying : false
    readonly property bool shuffleOn: activePlayer ? activePlayer.shuffle : false
    readonly property bool repeatOn: activePlayer ? activePlayer.loopState !== 0 : false

    function toggleWifi(): void {
        wifiOn = !wifiOn;
        Quickshell.execDetached(["nmcli", "radio", "wifi", wifiOn ? "on" : "off"]);
    }

    function toggleBluetooth(): void {
        bluetoothOn = !bluetoothOn;
        Quickshell.execDetached(["bluetoothctl", "power", bluetoothOn ? "on" : "off"]);
    }

    function togglePowerSaver(): void {
        powerSaverOn = !powerSaverOn;
        Quickshell.execDetached(["powerprofilesctl", "set", powerSaverOn ? "power-saver" : "balanced"]);
    }

    function setAccentName(name: string): void {
        if (["blue", "teal", "rose", "amber"].indexOf(name) < 0)
            return;
        root.accentName = name;
        Quickshell.execDetached([root.settingsHelper, "set", "accent", name]);
    }

    function setWallpaper(path: string): void {
        if (!path)
            return;
        root.wallpaperPath = path;
        Quickshell.execDetached([root.settingsHelper, "set", "wallpaper", path]);
    }

    function resetWallpaper(): void {
        root.wallpaperPath = root.defaultWallpaperPath;
        Quickshell.execDetached([root.settingsHelper, "reset", "wallpaper"]);
    }

    function setRecordAudioMode(mode: string): void {
        if (root.recordingActive || ["mute", "sound", "mic", "both"].indexOf(mode) < 0)
            return;
        root.recordAudioMode = mode;
        Quickshell.execDetached([root.settingsHelper, "set", "recordAudio", mode]);
    }

    property Process settingsLoader: Process {
        command: [root.settingsHelper, "dump"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const settings = JSON.parse(text.trim());
                    if (["blue", "teal", "rose", "amber"].indexOf(settings.accent) >= 0)
                        root.accentName = settings.accent;
                    if (["mute", "sound", "mic", "both"].indexOf(settings.recordAudio) >= 0)
                        root.recordAudioMode = settings.recordAudio;
                    if (settings.wallpaper)
                        root.wallpaperPath = settings.wallpaper;
                } catch (e) {
                    console.warn("Unable to load MikasaUI settings:", e);
                }
            }
        }
    }

    function togglePlayback(): void {
        if (!activePlayer)
            return;
        if (activePlayer.canTogglePlaying)
            activePlayer.togglePlaying();
        else if (activePlayer.isPlaying)
            activePlayer.pause();
        else
            activePlayer.play();
    }

    function nextTrack(): void {
        if (activePlayer && activePlayer.canGoNext)
            activePlayer.next();
    }

    function previousTrack(): void {
        if (activePlayer && activePlayer.canGoPrevious)
            activePlayer.previous();
    }

    function stopPlayback(): void {
        if (activePlayer)
            activePlayer.stop();
    }

    function toggleShuffle(): void {
        if (activePlayer && activePlayer.shuffleSupported)
            activePlayer.shuffle = !activePlayer.shuffle;
    }

    function toggleRepeat(): void {
        if (activePlayer && activePlayer.loopSupported)
            activePlayer.loopState = activePlayer.loopState === 0 ? 1 : 0;
    }

    function recordingAudioLabel(mode: string): string {
        switch (mode) {
        case "sound": return "System audio";
        case "mic": return "Microphone";
        case "both": return "System + mic";
        default: return "Muted";
        }
    }

    function startRecording(): void {
        if (root.recordingActive)
            return;
        const audio = root.recordAudioMode || "mute";
        root.recordActionAt = Date.now();
        Quickshell.execDetached([root.recordHelper, "start", "screen", audio]);
        root.recordingActive = true;
        root.recordingPaused = false;
        root.recordingFile = "";
        root.recordingAudio = audio;
        root.recordingArea = "screen";
        root.recordingStartedAt = Math.floor(Date.now() / 1000);
        root.recordingElapsed = 0;
        recordRefresh.restart();
    }

    function stopRecording(): void {
        if (!root.recordingActive)
            return;
        root.recordActionAt = Date.now();
        Quickshell.execDetached([root.recordHelper, "stop"]);
        root.recordingActive = false;
        root.recordingPaused = false;
        root.recordingFile = "";
        root.recordingElapsed = 0;
        recordRefresh.restart();
    }

    function toggleRecordingPause(): void {
        if (!root.recordingActive)
            return;
        root.recordActionAt = Date.now();
        Quickshell.execDetached([root.recordHelper, "toggle-pause"]);
        root.recordingPaused = !root.recordingPaused;
        recordRefresh.restart();
    }

    function takeScreenshot(region: bool): void {
        Quickshell.execDetached([root.screenshotHelper, region ? "region" : "full"]);
    }

    property Process recordStatus: Process {
        id: recordStatus

        command: [root.recordHelper, "status"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (Date.now() < root.recordActionAt + 200) {
                    recordRefresh.restart();
                    return;
                }
                const fields = {};
                const lines = text.trim().split("\n");
                for (let i = 0; i < lines.length; ++i) {
                    const eq = lines[i].indexOf("=");
                    if (eq > 0)
                        fields[lines[i].slice(0, eq)] = lines[i].slice(eq + 1);
                }
                const active = fields.active === "1";
                const wasActive = root.recordingActive;
                root.recordingActive = active;
                if (active) {
                    root.recordingPaused = fields.paused === "1";
                    root.recordingFile = fields.file || "";
                    root.recordingAudio = fields.audio || "mute";
                    root.recordingArea = fields.area || "screen";
                    const started = parseFloat(fields.started || "0");
                    if (started > 0) {
                        root.recordingStartedAt = started;
                        if (!wasActive)
                            root.recordingElapsed = Math.max(0, Math.floor(Date.now() / 1000 - started));
                    }
                } else {
                    root.recordingPaused = false;
                    root.recordingFile = "";
                    root.recordingElapsed = 0;
                }
            }
        }
    }

    property Timer recordRefresh: Timer {
        id: recordRefresh

        interval: 300
        repeat: false
        onTriggered: {
            if (!recordStatus.running)
                recordStatus.running = true;
        }
    }

    property Timer recordPoll: Timer {
        interval: 800
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!recordStatus.running && Date.now() >= root.recordActionAt + 300)
                recordStatus.running = true;
        }
    }

    property Timer recordTick: Timer {
        interval: 1000
        running: root.recordingActive && !root.recordingPaused
        repeat: true
        onTriggered: root.recordingElapsed += 1
    }

}
