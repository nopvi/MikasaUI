pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

QtObject {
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
    property int notificationCount: 0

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

}
