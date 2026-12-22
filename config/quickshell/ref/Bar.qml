import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar

    required property var theme

    screen: Quickshell.screens[0]
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: theme.barHeight
    exclusiveZone: theme.barHeight - 4
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "ref-bar"

    readonly property int activeWorkspace: Hyprland.focusedWorkspace?.id ?? 1
    readonly property string activeTitle: Hyprland.activeToplevel?.title || "Hyprland"
    property string clockText: ""
    property string batteryText: "--%"
    property string batteryStatus: "Unknown"
    property string cpuRamText: "CPU --%   RAM --%"
    property bool micMuted: false
    property string popupKind: ""
    property real popupX: 0
    property real popupProgress: 0
    property bool popupClosing: false
    property var pendingWifiNetwork: null
    property string wifiPassword: ""
    property string wifiError: ""
    property var audioOutputs: []
    property string defaultAudioOutput: ""
    property string powerProfile: "balanced"
    property date calendarDate: new Date()
    property int selectedCalendarDay: new Date().getDate()
    property var lyricLines: []
    property string lyricStatus: "idle"
    property string lyricRequestKey: ""
    property string lyricsKey: ""
    property real mediaPosition: 0
    property real mediaPositionOffset: 0
    property string positionProbePlayer: ""
    property string positionProbeTrack: ""
    property int positionProbeState: -1

    readonly property string activePlayerName: ShellState.activePlayer ? ShellState.activePlayer.dbusName : ""
    readonly property string mediaTrackKey: ShellState.trackArtist + "\u001f" + ShellState.trackTitle + "\u001f" + ShellState.trackAlbum + "\u001f" + Math.round(ShellState.trackLength || 0)
    readonly property int lyricLineIndex: {
        const lines = lyricLines;
        if (!lines || lines.length === 0)
            return -1;
        const pos = mediaPosition;
        let lo = 0;
        let hi = lines.length - 1;
        let found = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (lines[mid].time <= pos + 0.2) {
                found = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return found;
    }
    readonly property string currentLyric: lyricLineIndex >= 0 ? lyricLines[lyricLineIndex].text : ""
    readonly property bool showLyric: currentLyric.length > 0
    readonly property string mediaHeadline: showLyric ? currentLyric : (ShellState.trackTitle || "No media")
    readonly property string mediaSubline: {
        if (!ShellState.trackTitle)
            return "";
        if (showLyric)
            return ShellState.trackTitle + (ShellState.trackArtist ? " · " + ShellState.trackArtist : "");
        return ShellState.trackArtist || "";
    }

    onActivePlayerNameChanged: {
        bar.resetMediaPosition();
        bar.schedulePositionProbe(300);
    }

    onMediaTrackKeyChanged: {
        bar.lyricLines = [];
        bar.lyricStatus = "idle";
        bar.mediaPositionOffset = 0;
        bar.syncMediaPosition();
        bar.schedulePositionProbe(400);
        if (ShellState.trackTitle)
            lyricRequestTimer.restart();
    }

    readonly property int popupWidth: 360
    readonly property int popupOpenDuration: 500
    readonly property int popupCloseDuration: 200
    readonly property var wifiDevice: {
        const devices = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devices.length; ++i) {
            if (devices[i].type === DeviceType.Wifi)
                return devices[i];
        }
        return null;
    }
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property var calendarCells: {
        const first = new Date(calendarDate.getFullYear(), calendarDate.getMonth(), 1);
        const offset = (first.getDay() + 6) % 7;
        const days = new Date(calendarDate.getFullYear(), calendarDate.getMonth() + 1, 0).getDate();
        const cells = [];
        for (let i = 0; i < 42; ++i) {
            const day = i - offset + 1;
            cells.push(day > 0 && day <= days ? day : 0);
        }
        return cells;
    }

    function launch(program: string): void {
        Quickshell.execDetached([program]);
    }

    function togglePopup(kind: string, anchorItem: Item): void {
        if (popupKind === kind) {
            closePopup();
            return;
        }
        const point = anchorItem.mapToItem(bar.contentItem, 0, anchorItem.height);
        popupX = Math.max(10, Math.min(bar.width - popupWidth - 10, point.x + anchorItem.width / 2 - popupWidth / 2));
        popupIn.stop();
        popupOut.stop();
        popupProgress = 0;
        popupClosing = false;
        popupKind = kind;
        popupIn.start();
        if (kind === "wifi" && wifiDevice)
            wifiDevice.scannerEnabled = true;
        if (kind === "bluetooth" && bluetoothAdapter) {
            bluetoothAdapter.discovering = true;
            bluetoothScanTimer.restart();
        }
        if (kind === "sound")
            audioOutputsProc.running = true;
    }

    function closePopup(): void {
        if (popupKind === "" || popupClosing)
            return;
        popupClosing = true;
        popupOut.restart();
    }

    function setPopupVolume(value: real): void {
        ShellState.volume = Math.max(0, Math.min(1, value));
        popupVolumeDebounce.restart();
    }

    function moveCalendarMonth(amount: int): void {
        calendarDate = new Date(calendarDate.getFullYear(), calendarDate.getMonth() + amount, 1);
        selectedCalendarDay = 1;
    }

    function connectWifi(network: var): void {
        wifiError = "";
        pendingWifiNetwork = network;
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
        } else {
            wifiPassword = "";
            popupKind = "wifi-password";
        }
    }

    function connectWifiWithPassword(): void {
        if (!pendingWifiNetwork || wifiPassword.length === 0)
            return;
        pendingWifiNetwork.connectWithPsk(wifiPassword);
        wifiPassword = "";
        popupKind = "wifi";
    }

    function setPowerProfile(profile: string): void {
        Quickshell.execDetached(["powerprofilesctl", "set", profile]);
        bar.powerProfile = profile;
        ShellState.powerSaverOn = profile === "power-saver";
        powerProfileRefresh.restart();
    }

    function runSessionAction(action: string): void {
        bar.closePopup();
        if (action === "logout")
            Quickshell.execDetached(["hyprctl", "dispatch", "exit"]);
        else if (action === "restart")
            Quickshell.execDetached(["systemctl", "reboot"]);
        else if (action === "shutdown")
            Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function runTrayAppAction(action: string, item: var): void {
        if (action === "open") {
            item.activate();
            bar.closePopup();
            return;
        }
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/qs-tray-app",
            "kill",
            item.id,
            item.title || ""
        ]);
    }

    function parseLrc(raw): var {
        const lines = [];
        const rows = String(raw || "").split(/\r?\n/);
        let offset = 0;
        for (const row of rows) {
            const off = row.match(/^\s*\[offset:([+-]?\d+)\]\s*$/i);
            if (off)
                offset = parseInt(off[1], 10) / 1000;
        }
        const stamp = /\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]/g;
        for (const row of rows) {
            const times = [];
            let match;
            stamp.lastIndex = 0;
            while ((match = stamp.exec(row)) !== null) {
                const minutes = parseInt(match[1], 10);
                const seconds = parseInt(match[2], 10);
                let fraction = 0;
                if (match[3])
                    fraction = parseInt(match[3], 10) / Math.pow(10, match[3].length);
                times.push(Math.max(0, minutes * 60 + seconds + fraction - offset));
            }
            if (times.length === 0)
                continue;
            const text = row.replace(stamp, "").replace(/<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>/g, "").trim();
            if (text.length === 0)
                continue;
            for (const time of times)
                lines.push({ time: time, text: text });
        }
        lines.sort((a, b) => a.time - b.time);
        return lines;
    }

    function syncMediaPosition(): void {
        const player = ShellState.activePlayer;
        if (!player) {
            bar.mediaPosition = 0;
            return;
        }
        bar.mediaPosition = Math.max(0, Number(player.position || 0) + bar.mediaPositionOffset);
    }

    function resetMediaPosition(): void {
        bar.mediaPositionOffset = 0;
        bar.syncMediaPosition();
    }

    function schedulePositionProbe(delay: int): void {
        if (!ShellState.activePlayer)
            return;
        positionProbeDebounce.interval = delay;
        positionProbeDebounce.restart();
    }

    // Quickshell extrapolates MPRIS Position and only re-reads it on seek, track or
    // state changes. Spotify can report a lagging position at those moments, which
    // leaves the extrapolation offset for the whole track. Poll the player's real
    // position and correct the offset while it plays.
    function probeMediaPosition(): void {
        const player = ShellState.activePlayer;
        if (!player || !player.dbusName || !player.positionSupported || positionProbe.running)
            return;
        bar.positionProbePlayer = player.dbusName;
        bar.positionProbeTrack = bar.mediaTrackKey;
        bar.positionProbeState = player.playbackState;
        positionProbe.command = [
            "busctl", "--user", "get-property",
            player.dbusName,
            "/org/mpris/MediaPlayer2",
            "org.mpris.MediaPlayer2.Player",
            "Position"
        ];
        positionProbe.running = true;
    }

    function requestLyrics(): void {
        if (!ShellState.trackTitle) {
            bar.lyricLines = [];
            bar.lyricStatus = "idle";
            bar.lyricsKey = "";
            return;
        }
        const key = bar.mediaTrackKey;
        if (key === bar.lyricsKey && bar.lyricStatus !== "idle" && bar.lyricStatus !== "error")
            return;
        bar.lyricsKey = key;
        bar.lyricRequestKey = key;
        bar.lyricLines = [];
        bar.lyricStatus = "loading";
        lyricsProc.running = false;
        lyricsProc.command = [
            "python3",
            Quickshell.env("HOME") + "/.local/bin/qs-lyrics",
            "--artist", ShellState.trackArtist || "",
            "--title", ShellState.trackTitle || "",
            "--album", ShellState.trackAlbum || "",
            "--duration", String(Math.round(ShellState.trackLength || 0)),
            "--url", ShellState.trackUrl || ""
        ];
        lyricsProc.running = true;
    }

    function refreshLyrics(): void {
        bar.lyricsKey = "";
        bar.requestLyrics();
    }

    function updateClock(): void {
        const days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
        const d = new Date();
        const dd = String(d.getDate()).padStart(2, "0");
        const mm = String(d.getMonth() + 1).padStart(2, "0");
        const hh = String(d.getHours()).padStart(2, "0");
        const mi = String(d.getMinutes()).padStart(2, "0");
        clockText = `${days[d.getDay()]}, ${dd}/${mm}/${d.getFullYear()}   ${hh}:${mi}`;
    }

    Component.onCompleted: {
        updateClock();
        bar.syncMediaPosition();
        if (ShellState.trackTitle)
            lyricRequestTimer.restart();
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: bar.updateClock()
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: batProc.running = true
    }

    Process {
        id: batProc
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -d \"$b\" ] || continue; cat \"$b/capacity\"; cat \"$b/status\"; exit; done"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length > 0 && lines[0].length > 0)
                    bar.batteryText = lines[0] + "%";
                if (lines.length > 1)
                    bar.batteryStatus = lines[1];
            }
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sysProc.running = true
    }

    Timer {
        id: popupVolumeDebounce
        interval: 80
        onTriggered: Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(ShellState.volume * 100) + "%"])
    }

    Timer {
        id: bluetoothScanTimer
        interval: 12000
        onTriggered: {
            if (bar.bluetoothAdapter)
                bar.bluetoothAdapter.discovering = false;
        }
    }

    Timer {
        id: powerProfileRefresh
        interval: 250
        onTriggered: powerProfileProc.running = true
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: powerProfileProc.running = true
    }

    Timer {
        id: lyricRequestTimer
        interval: 350
        repeat: false
        onTriggered: bar.requestLyrics()
    }

    Timer {
        id: positionProbeDebounce
        interval: 400
        repeat: false
        onTriggered: bar.probeMediaPosition()
    }

    Timer {
        interval: 1000
        repeat: true
        running: ShellState.playing && ShellState.activePlayer !== null
        onTriggered: bar.probeMediaPosition()
    }

    Timer {
        interval: 150
        repeat: true
        running: ShellState.playing && ShellState.activePlayer !== null
        onTriggered: bar.syncMediaPosition()
    }

    Connections {
        target: ShellState.activePlayer
        ignoreUnknownSignals: true
        function onPositionChanged(): void {
            bar.syncMediaPosition();
            bar.schedulePositionProbe(250);
        }
        function onTrackChanged(): void { bar.syncMediaPosition(); }
        function onIsPlayingChanged(): void {
            bar.resetMediaPosition();
            bar.schedulePositionProbe(300);
        }
    }

    Process {
        id: positionProbe
        command: ["true"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const match = /^[xt]\s+(-?\d+)\s*$/.exec(text.trim());
                const player = ShellState.activePlayer;
                if (!match || !player)
                    return;
                if (player.dbusName !== bar.positionProbePlayer)
                    return;
                if (bar.mediaTrackKey !== bar.positionProbeTrack || player.playbackState !== bar.positionProbeState)
                    return;
                const real = Number(match[1]) / 1000000;
                if (!isFinite(real) || real < 0)
                    return;
                const drift = real - Number(player.position || 0);
                bar.mediaPositionOffset = Math.abs(drift) > 1.0 ? drift : 0;
                bar.syncMediaPosition();
            }
        }
    }

    Process {
        id: lyricsProc
        command: ["true"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (bar.lyricRequestKey !== bar.mediaTrackKey)
                    return;
                let data = null;
                try {
                    data = JSON.parse(text.trim());
                } catch (e) {
                    data = null;
                }
                if (data && data.status === "ok" && data.synced && data.lyrics) {
                    const parsed = bar.parseLrc(data.lyrics);
                    bar.lyricLines = parsed;
                    bar.lyricStatus = parsed.length > 0 ? "synced" : "none";
                } else if (data && data.status === "instrumental") {
                    bar.lyricLines = [];
                    bar.lyricStatus = "instrumental";
                } else if (data && (data.status === "notfound" || data.status === "plain")) {
                    bar.lyricLines = [];
                    bar.lyricStatus = data.status;
                } else {
                    bar.lyricLines = [];
                    bar.lyricStatus = "error";
                }
            }
        }
    }

    SequentialAnimation {
        id: mediaTextAnim
        NumberAnimation {
            target: mediaHeadlineText
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 220
            easing.type: Easing.OutQuad
        }
    }

    NumberAnimation {
        id: popupIn
        target: bar
        property: "popupProgress"
        from: 0
        to: 1
        duration: bar.popupOpenDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1]
        onFinished: bar.popupClosing = false
    }

    NumberAnimation {
        id: popupOut
        target: bar
        property: "popupProgress"
        from: 1
        to: 0
        duration: bar.popupCloseDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.34, 0.8, 0.34, 1, 1, 1]
        onFinished: {
            bar.popupKind = "";
            bar.popupClosing = false;
        }
    }

    Process {
        id: audioOutputsProc
        command: ["sh", "-c", "pactl get-default-sink; wpctl get-volume @DEFAULT_AUDIO_SOURCE@; pactl --format=json list sinks"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const firstSplit = text.indexOf("\n");
                if (firstSplit < 0)
                    return;
                bar.defaultAudioOutput = text.slice(0, firstSplit).trim();
                const secondSplit = text.indexOf("\n", firstSplit + 1);
                if (secondSplit < 0)
                    return;
                bar.micMuted = text.slice(firstSplit + 1, secondSplit).includes("[MUTED]");
                try {
                    bar.audioOutputs = JSON.parse(text.slice(secondSplit + 1));
                } catch (e) {
                    bar.audioOutputs = [];
                }
            }
        }
    }

    Process {
        id: powerProfileProc
        command: ["powerprofilesctl", "get"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const profile = text.trim();
                if (profile.length > 0) {
                    bar.powerProfile = profile;
                    ShellState.powerSaverOn = profile === "power-saver";
                }
            }
        }
    }

    Connections {
        target: bar.pendingWifiNetwork
        function onConnectionFailed(reason): void {
            bar.wifiError = "Gagal terhubung ke jaringan. Periksa kata sandi dan coba lagi.";
            bar.popupKind = "wifi-password";
        }
    }

    Process {
        id: sysProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-sysinfo"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim();
                if (v.length > 0)
                    bar.cpuRamText = v;
            }
        }
    }

    // ---------------- Left ----------------
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Pill {
            id: launcherPill
            bg: bar.theme.barPill
            hPadding: 12
            interactive: true
            onClicked: bar.launch("fuzzel")
            Image {
                width: 19
                height: 19
                source: Qt.resolvedUrl("assets/hyprland.svg")
                fillMode: Image.PreserveAspectFit
            }
        }

        Pill {
            bg: bar.theme.barPill
            hPadding: 14
            spacing: 10
            Repeater {
                model: 6
                Text {
                    required property int index
                    readonly property int workspaceId: index + 1
                    text: String(workspaceId)
                    color: bar.theme.text
                    opacity: bar.activeWorkspace === workspaceId ? 1 : 0.5
                    font.family: bar.theme.fontFamily
                    font.pixelSize: 14
                    font.weight: bar.activeWorkspace === workspaceId ? 600 : 400
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Hyprland.dispatch('hl.dsp.focus({ workspace = "' + parent.workspaceId + '" })')
                    }
                }
            }
        }

        Pill {
            bg: bar.theme.barPill
            hPadding: 13
            spacing: 7
            interactive: true
            onClicked: bar.launch(Quickshell.env("HOME") + "/.local/bin/qs-window-menu")
            Icon {
                name: "diamond"
                iconSize: 16
                filled: false
                color: bar.theme.text
            }
            Text {
                text: bar.activeTitle
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 14
                font.weight: 500
                width: Math.min(implicitWidth, 230)
                elide: Text.ElideRight
            }
        }
    }

    // ---------------- Center media control ----------------
    Pill {
        id: mediaPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        bg: bar.theme.barPill
        pillHeight: 38
        hPadding: 9
        spacing: 9
        interactive: true

        Behavior on implicitWidth {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }

        Item {
            width: 28
            height: 28

            Rectangle {
                anchors.fill: parent
                radius: 8
                color: "#33162a47"
                clip: true

                Image {
                    id: mediaArt
                    anchors.fill: parent
                    source: ShellState.trackArtUrl || ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: status === Image.Ready
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !mediaArt.visible
                    name: "music_note"
                    iconSize: 16
                    color: bar.theme.text
                }
            }

            Rectangle {
                width: 14
                height: 14
                radius: 7
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -2
                anchors.bottomMargin: -2
                color: "#e6112439"
                border.width: 1
                border.color: "#66a9c4e8"

                Icon {
                    anchors.centerIn: parent
                    name: ShellState.playing ? "pause" : "play_arrow"
                    iconSize: 9
                    color: "#f2f6fd"
                }
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: -1

            Text {
                id: mediaHeadlineText
                text: bar.mediaHeadline
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: bar.showLyric ? 13 : 14
                font.weight: 500
                width: Math.min(implicitWidth, 330)
                elide: Text.ElideRight
                onTextChanged: mediaTextAnim.restart()
            }

            Text {
                visible: text.length > 0
                text: bar.mediaSubline
                color: bar.theme.textDim
                opacity: 0.9
                font.family: bar.theme.fontFamily
                font.pixelSize: 10
                font.weight: 400
                width: Math.min(implicitWidth, 330)
                elide: Text.ElideRight
            }
        }

        onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    bar.launch(Quickshell.env("HOME") + "/.local/bin/qs-kew-toggle");
                else
                    ShellState.togglePlayback();
        }
    }

    // ---------------- Right ----------------
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Pill {
            id: connectivityPill
            bg: bar.theme.barPill
            hPadding: 12
            spacing: 9
            Item {
                id: wifiIcon
                width: 19; height: 22
                Icon { anchors.fill: parent; name: ShellState.wifiOn ? "wifi" : "wifi_off"; iconSize: 17; color: bar.theme.text; opacity: ShellState.wifiOn ? 1 : 0.45 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => mouse.button === Qt.RightButton ? ShellState.toggleWifi() : bar.togglePopup("wifi", connectivityPill)
                }
            }
            Item {
                id: bluetoothIcon
                width: 19; height: 22
                Icon { anchors.fill: parent; name: ShellState.bluetoothOn ? "bluetooth" : "bluetooth_disabled"; iconSize: 16; color: bar.theme.text; opacity: ShellState.bluetoothOn ? 1 : 0.45 }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => mouse.button === Qt.RightButton ? ShellState.toggleBluetooth() : bar.togglePopup("bluetooth", connectivityPill)
                }
            }
            Item {
                id: powerIcon
                width: 19; height: 22
                Icon { anchors.fill: parent; name: ShellState.powerSaverOn ? "energy_savings_leaf" : "brightness_5"; iconSize: 17; color: bar.theme.text; opacity: ShellState.powerSaverOn ? 1 : 0.75 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.togglePopup("power", connectivityPill) }
            }
            Item {
                width: 19; height: 22
                Icon { anchors.fill: parent; name: ShellState.dnd ? "notifications_off" : "notifications"; iconSize: 16; color: bar.theme.text; opacity: ShellState.dnd ? 1 : 0.75 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs", "-p", Quickshell.env("HOME") + "/.config/quickshell/ref", "ipc", "call", "sidebar", "toggleDnd"]) }
            }
        }

        Pill {
            id: backgroundAppsPill
            bg: bar.theme.barPill
            hPadding: 11
            spacing: 5
            interactive: true
            onClicked: bar.togglePopup("apps", backgroundAppsPill)

            Icon {
                name: "apps"
                iconSize: 17
                color: bar.theme.text
            }
            Text {
                visible: SystemTray.items.values.length > 0
                text: String(SystemTray.items.values.length)
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 11
                font.weight: 600
            }
        }

        Pill {
            id: systemPill
            bg: bar.theme.barPill
            hPadding: 12
            spacing: 7
            interactive: true
            onClicked: bar.togglePopup("system", systemPill)
            Icon { name: "developer_board"; iconSize: 15; color: bar.theme.text }
            Text {
                text: bar.cpuRamText
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 12
                font.weight: 500
            }
        }

        Pill {
            id: batteryPill
            bg: bar.theme.barPill
            hPadding: 12
            spacing: 6
            interactive: true
            onClicked: bar.togglePopup("power", batteryPill)
            Icon {
                name: bar.batteryStatus === "Charging" ? "battery_charging_full"
                    : Number.parseInt(bar.batteryText) > 75 ? "battery_full"
                    : Number.parseInt(bar.batteryText) > 45 ? "battery_5_bar"
                    : Number.parseInt(bar.batteryText) > 20 ? "battery_3_bar" : "battery_1_bar"
                iconSize: 17
                color: bar.theme.text
            }
            Text {
                text: bar.batteryText
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 13
                font.weight: 500
            }
        }

        Pill {
            id: volumePill
            bg: bar.theme.barPill
            hPadding: 12
            spacing: 6
            interactive: true
            onClicked: mouse => mouse.button === Qt.RightButton
                ? Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                : bar.togglePopup("sound", volumePill)
            onWheel: event => {
                const delta = event.angleDelta.y > 0 ? "5%+" : "5%-";
                Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", delta]);
            }
            Icon {
                name: ShellState.muted ? "volume_off" : "volume_up"
                iconSize: 17
                color: bar.theme.text
            }
            Text {
                text: Math.round(ShellState.volume * 100) + "%"
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 13
                font.weight: 500
            }
        }

        Pill {
            id: clockPill
            bg: bar.theme.barPill
            hPadding: 13
            spacing: 8
            interactive: true
            onClicked: bar.togglePopup("calendar", clockPill)
            Icon { name: "schedule"; iconSize: 16; color: bar.theme.text }
            Text {
                text: bar.clockText
                color: bar.theme.text
                font.family: bar.theme.fontFamily
                font.pixelSize: 13
                font.weight: 500
            }
        }

        Pill {
            id: profilePill
            bg: bar.theme.barPill
            hPadding: 10
            interactive: true
            onClicked: bar.togglePopup("session", profilePill)

            Icon {
                name: "account_circle"
                iconSize: 19
                color: bar.theme.text
            }
        }
    }

    PopupWindow {
        id: quickPopup

        anchor.window: bar
        anchor.rect.x: bar.popupX
        anchor.rect.y: bar.height
        implicitWidth: bar.popupWidth
        implicitHeight: bar.popupKind === "calendar" ? 430
              : bar.popupKind === "wifi" ? 500
              : bar.popupKind === "wifi-password" ? 300
              : bar.popupKind === "bluetooth" ? 450
              : bar.popupKind === "sound" ? 460
              : bar.popupKind === "power" ? 280
              : bar.popupKind === "session" ? 240
              : bar.popupKind === "apps" ? Math.min(520, 170 + SystemTray.items.values.length * 62) : 220
        visible: bar.popupKind !== ""
        grabFocus: true
        color: "transparent"
        onVisibleChanged: {
            if (!visible && bar.popupKind !== "") {
                popupOut.stop();
                bar.popupKind = "";
                bar.popupProgress = 0;
                bar.popupClosing = false;
            }
        }

        Rectangle {
            id: popupCard
            anchors.fill: parent
            radius: 18
            color: "#f018263b"
            border.width: 1
            border.color: "#508da9c7"
            clip: true
            focus: true
            opacity: bar.popupProgress
            scale: 0.965 + 0.035 * bar.popupProgress
            y: (1 - bar.popupProgress) * -7
            Keys.onEscapePressed: bar.closePopup()

            Column {
                anchors.fill: parent
                anchors.margins: 17
                spacing: 12

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        width: parent.width - 35
                        anchors.verticalCenter: parent.verticalCenter
                        text: bar.popupKind === "wifi" ? "Wi‑Fi"
                            : bar.popupKind === "wifi-password" ? "Wi‑Fi Password"
                            : bar.popupKind === "bluetooth" ? "Bluetooth"
                            : bar.popupKind === "sound" ? "Sound"
                            : bar.popupKind === "calendar" ? "Calendar"
                            : bar.popupKind === "power" ? "Battery & power"
                            : bar.popupKind === "session" ? "Session"
                            : bar.popupKind === "apps" ? "Background apps"
                            : "System"
                        color: bar.theme.text
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 18
                        font.weight: 600
                        elide: Text.ElideRight
                    }

                    Item {
                        width: 26
                        height: 22
                        Icon {
                            anchors.fill: parent
                            name: "close"
                            iconSize: 18
                            color: bar.theme.textDim
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.closePopup()
                        }
                    }
                }

                // Wi-Fi network selector
                Column {
                    visible: bar.popupKind === "wifi"
                    width: parent.width
                    spacing: 10

                    Row {
                        width: parent.width
                        height: 40
                        spacing: 8
                        Column {
                            width: parent.width - 58
                            Text { text: ShellState.wifiOn ? "On" : "Off"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 14; font.weight: 500 }
                            Text { text: bar.wifiDevice && bar.wifiDevice.connected ? "Connected to network" : "Select a network to connect"; color: bar.theme.textMuted; font.family: bar.theme.fontFamily; font.pixelSize: 11 }
                        }
                        Rectangle {
                            width: 48; height: 27; radius: 14
                            anchors.verticalCenter: parent.verticalCenter
                            color: ShellState.wifiOn ? "#7898c4" : "#5c6674"
                            Rectangle { width: 21; height: 21; radius: 11; y: 3; x: ShellState.wifiOn ? parent.width - width - 3 : 3; color: "#f2f5fa" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWifi() }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: "#35d6e0eb" }

                    Text {
                        visible: !bar.wifiDevice || !bar.wifiDevice.networks || bar.wifiDevice.networks.values.length === 0
                        width: parent.width
                        text: ShellState.wifiOn ? "Scanning for networks…" : "Turn on Wi‑Fi to see available networks."
                        color: bar.theme.textMuted
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 18
                    }

                    ListView {
                        width: parent.width
                        height: 350
                        clip: true
                        spacing: 3
                        model: bar.wifiDevice ? bar.wifiDevice.networks : null

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 46
                            radius: 10
                            color: "#1b314a"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 9

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: modelData.connected ? "wifi" : (modelData.security === WifiSecurityType.Open ? "wifi" : "wifi_lock")
                                    iconSize: 18
                                    color: modelData.connected ? "#b6d0f5" : bar.theme.textDim
                                }

                                Column {
                                    width: parent.width - 70
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text {
                                        width: parent.width
                                        text: modelData.name || "Unnamed network"
                                        color: bar.theme.text
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 13
                                        font.weight: modelData.connected ? 600 : 400
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: modelData.connected ? "Connected" : modelData.known ? "Saved" : Math.round(modelData.signalStrength * 100) + "% signal"
                                        color: modelData.connected ? "#a9c6ed" : bar.theme.textMuted
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 10
                                    }
                                }

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: modelData.connected ? "check" : "chevron_right"
                                    iconSize: 17
                                    color: bar.theme.textDim
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected)
                                        return;
                                    bar.connectWifi(modelData);
                                }
                            }
                        }
                    }
                }

                // Wi-Fi password prompt for a secured network with no saved credentials
                Column {
                    visible: bar.popupKind === "wifi-password"
                    width: parent.width
                    spacing: 13

                    Text {
                        width: parent.width
                        text: bar.pendingWifiNetwork ? "Connect to " + bar.pendingWifiNetwork.name : "Enter the network password"
                        color: bar.theme.textDim
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 13
                        wrapMode: Text.Wrap
                    }

                    TextField {
                        id: wifiPasswordField
                        width: parent.width
                        focus: bar.popupKind === "wifi-password"
                        placeholderText: "Wi‑Fi Password"
                        echoMode: TextInput.Password
                        text: bar.wifiPassword
                        color: bar.theme.text
                        font.family: bar.theme.fontFamily
                        onTextChanged: bar.wifiPassword = text
                        onAccepted: bar.connectWifiWithPassword()
                        background: Rectangle { radius: 9; color: "#223750"; border.width: 1; border.color: "#6484ad" }
                    }

                    Text {
                        visible: bar.wifiError.length > 0
                        width: parent.width
                        text: bar.wifiError
                        color: "#ffaaa8"
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }

                    Row {
                        anchors.right: parent.right
                        spacing: 9
                        Rectangle {
                            width: 82; height: 34; radius: 10; color: "#263951"
                            Text { anchors.centerIn: parent; text: "Cancel"; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.popupKind = "wifi" }
                        }
                        Rectangle {
                            width: 105; height: 34; radius: 10; color: "#6687b4"
                            Text { anchors.centerIn: parent; text: "Connect"; color: "#ffffff"; font.family: bar.theme.fontFamily; font.pixelSize: 12; font.weight: 600 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.connectWifiWithPassword() }
                        }
                    }
                }

                // Bluetooth devices
                Column {
                    visible: bar.popupKind === "bluetooth"
                    width: parent.width
                    spacing: 10

                    Row {
                        width: parent.width
                        height: 40
                        Column {
                            width: parent.width - 58
                            Text { text: ShellState.bluetoothOn ? "On" : "Off"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 14; font.weight: 500 }
                            Text { text: bar.bluetoothAdapter && bar.bluetoothAdapter.discovering ? "Searching for devices…" : "Saved devices nearby"; color: bar.theme.textMuted; font.family: bar.theme.fontFamily; font.pixelSize: 11 }
                        }
                        Rectangle {
                            width: 48; height: 27; radius: 14
                            anchors.verticalCenter: parent.verticalCenter
                            color: ShellState.bluetoothOn ? "#7898c4" : "#5c6674"
                            Rectangle { width: 21; height: 21; radius: 11; y: 3; x: ShellState.bluetoothOn ? parent.width - width - 3 : 3; color: "#f2f5fa" }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleBluetooth() }
                        }
                    }

                    Rectangle { width: parent.width; height: 1; color: "#35d6e0eb" }

                    Text {
                        visible: !bar.bluetoothAdapter || !bar.bluetoothAdapter.devices || bar.bluetoothAdapter.devices.values.length === 0
                        width: parent.width
                        text: ShellState.bluetoothOn ? "No Bluetooth devices found yet." : "Turn on Bluetooth to search for devices."
                        color: bar.theme.textMuted
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 15
                    }

                    ListView {
                        width: parent.width
                        height: 290
                        clip: true
                        spacing: 3
                        model: bar.bluetoothAdapter ? bar.bluetoothAdapter.devices : null

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 47
                            radius: 10
                            color: "#1b314a"
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 10
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.connected ? "bluetooth_connected" : "bluetooth"; iconSize: 18; color: bar.theme.textDim }
                                Column {
                                    width: parent.width - 80
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text { width: parent.width; text: modelData.name || modelData.deviceName || "Device"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 13; elide: Text.ElideRight }
                                    Text { text: modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "% battery" : "Connected") : modelData.paired ? "Saved" : "Not paired"; color: bar.theme.textMuted; font.family: bar.theme.fontFamily; font.pixelSize: 10 }
                                }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"; color: "#b7c9df"; font.family: bar.theme.fontFamily; font.pixelSize: 10 }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected)
                                        modelData.disconnect();
                                    else if (modelData.paired)
                                        modelData.connect();
                                    else
                                        modelData.pair();
                                }
                            }
                        }
                    }
                }

                // Sound output and volume
                Column {
                    visible: bar.popupKind === "sound"
                    width: parent.width
                    spacing: 13

                    Row {
                        width: parent.width
                        height: 28
                        Icon { anchors.verticalCenter: parent.verticalCenter; name: ShellState.muted ? "volume_off" : "volume_up"; iconSize: 19; color: bar.theme.text }
                        Text { anchors.verticalCenter: parent.verticalCenter; leftPadding: 8; text: "Volume"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 14; font.weight: 500 }
                        Item { width: parent.width - 150; height: 1 }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(ShellState.volume * 100) + "%"; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 12 }
                    }

                    Item {
                        id: quickVolumeTrack
                        width: parent.width
                        height: 32
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#718096" }
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: ShellState.volume * parent.width; height: 6; radius: 3; color: "#85a5d0" }
                        Rectangle { width: 20; height: 20; radius: 10; anchors.verticalCenter: parent.verticalCenter; x: ShellState.volume * (quickVolumeTrack.width - width); color: "#f0f3f8" }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onPressed: mouse => bar.setPopupVolume(mouse.x / width)
                            onPositionChanged: mouse => { if (pressed) bar.setPopupVolume(mouse.x / width); }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        Rectangle {
                            width: (parent.width - 8) / 2; height: 34; radius: 10; color: "#223750"
                            Text { anchors.centerIn: parent; text: ShellState.muted ? "Unmute output" : "Mute output"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 11 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]) }
                        }
                        Rectangle {
                            width: (parent.width - 8) / 2; height: 34; radius: 10; color: "#223750"
                            Text { anchors.centerIn: parent; text: bar.micMuted ? "Unmute microphone" : "Mute microphone"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 11 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]) }
                        }
                    }

                    Text { text: "Sound output"; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 11; font.weight: 600 }

                    ListView {
                        width: parent.width
                        height: 235
                        clip: true
                        spacing: 4
                        model: bar.audioOutputs
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 43
                            radius: 10
                            color: modelData.name === bar.defaultAudioOutput ? "#345071" : "#1b314a"
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 10
                                spacing: 9
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.name === bar.defaultAudioOutput ? "volume_up" : "speaker"; iconSize: 17; color: bar.theme.textDim }
                                Text {
                                    width: parent.width - 45
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.description || modelData.name
                                    color: bar.theme.text
                                    font.family: bar.theme.fontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    bar.defaultAudioOutput = modelData.name;
                                    Quickshell.execDetached(["pactl", "set-default-sink", modelData.name]);
                                }
                            }
                        }
                    }
                }

                // Inline calendar
                Column {
                    visible: bar.popupKind === "calendar"
                    width: parent.width
                    spacing: 13

                    Row {
                        width: parent.width
                        height: 34
                        spacing: 10
                        Item {
                            width: 32; height: 32
                            Icon { anchors.fill: parent; name: "chevron_left"; iconSize: 19; color: bar.theme.textDim }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.moveCalendarMonth(-1) }
                        }
                        Text {
                            width: parent.width - 84
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignHCenter
                            property var months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
                            text: months[bar.calendarDate.getMonth()] + " " + bar.calendarDate.getFullYear()
                            color: bar.theme.text
                            font.family: bar.theme.fontFamily
                            font.pixelSize: 15
                            font.weight: 600
                        }
                        Item {
                            width: 32; height: 32
                            Icon { anchors.fill: parent; name: "chevron_right"; iconSize: 19; color: bar.theme.textDim }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.moveCalendarMonth(1) }
                        }
                    }

                    Grid {
                        width: parent.width
                        columns: 7
                        spacing: 2
                        Repeater {
                            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                            Text {
                                required property var modelData
                                width: (parent.width - 12) / 7
                                height: 22
                                text: modelData
                                color: bar.theme.textMuted
                                font.family: bar.theme.fontFamily
                                font.pixelSize: 10
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                        Repeater {
                            model: bar.calendarCells
                            Rectangle {
                                required property var modelData
                                width: (parent.width - 12) / 7
                                height: 31
                                radius: 10
                                readonly property bool selected: modelData === bar.selectedCalendarDay
                                color: selected ? "#6888b5" : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData > 0 ? String(modelData) : ""
                                    color: parent.selected ? "#ffffff" : bar.theme.text
                                    font.family: bar.theme.fontFamily
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: modelData > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: bar.selectedCalendarDay = modelData
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: {
                            const d = new Date(bar.calendarDate.getFullYear(), bar.calendarDate.getMonth(), bar.selectedCalendarDay);
                            const weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
                            const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
                            return weekdays[d.getDay()] + ", " + months[d.getMonth()] + " " + d.getDate() + ", " + d.getFullYear();
                        }
                        color: bar.theme.textDim
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 12
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 92; height: 30; radius: 9; color: "#223750"
                        Text { anchors.centerIn: parent; text: "Today"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 11 }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                bar.calendarDate = new Date();
                                bar.selectedCalendarDay = bar.calendarDate.getDate();
                            }
                        }
                    }
                }

                // Power profile chooser
                Column {
                    visible: bar.popupKind === "power"
                    width: parent.width
                    spacing: 8

                    Text { text: "Power profile"; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 12 }

                    Repeater {
                        model: [
                            { name: "power-saver", title: "Power saver", subtitle: "Prioritize battery life", icon: "energy_savings_leaf" },
                            { name: "balanced", title: "Balanced", subtitle: "Normal everyday use", icon: "balance" },
                            { name: "performance", title: "Performance", subtitle: "Prioritize system speed", icon: "speed" }
                        ]
                        Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 49
                            radius: 10
                            color: bar.powerProfile === modelData.name ? "#345071" : "#1b314a"
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 10
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; iconSize: 18; color: bar.theme.textDim }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1
                                    Text { text: modelData.title; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 12; font.weight: 500 }
                                    Text { text: modelData.subtitle; color: bar.theme.textMuted; font.family: bar.theme.fontFamily; font.pixelSize: 9 }
                                }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.setPowerProfile(modelData.name) }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "Battery " + bar.batteryText + " · " + bar.batteryStatus
                        color: bar.theme.textMuted
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 11
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 3
                    }
                }

                // Session actions
                Column {
                    visible: bar.popupKind === "session"
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: [
                            { action: "logout", title: "Log out", subtitle: "End this desktop session", icon: "logout" },
                            { action: "restart", title: "Restart", subtitle: "Restart the computer", icon: "restart_alt" },
                            { action: "shutdown", title: "Shut down", subtitle: "Power off the computer", icon: "power_settings_new" }
                        ]

                        Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 46
                            radius: 10
                            color: sessionActionArea.containsMouse ? "#294361" : "#1b314a"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 11
                                anchors.rightMargin: 11
                                spacing: 10

                                Icon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: modelData.icon
                                    iconSize: 18
                                    color: bar.theme.textDim
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: modelData.title
                                        color: bar.theme.text
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 12
                                        font.weight: 500
                                    }
                                    Text {
                                        text: modelData.subtitle
                                        color: bar.theme.textMuted
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 9
                                    }
                                }
                            }

                            MouseArea {
                                id: sessionActionArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: bar.runSessionAction(modelData.action)
                            }
                        }
                    }
                }

                // Running status-notifier apps, with actions for opening or terminating them.
                Column {
                    visible: bar.popupKind === "apps"
                    width: parent.width
                    spacing: 8

                    Text {
                        visible: SystemTray.items.values.length === 0
                        width: parent.width
                        text: "No background apps are registered."
                        color: bar.theme.textMuted
                        font.family: bar.theme.fontFamily
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        topPadding: 18
                        bottomPadding: 18
                    }

                    ListView {
                        width: parent.width
                        height: SystemTray.items.values.length === 0 ? 0 : Math.min(350, SystemTray.items.values.length * 58)
                        spacing: 6
                        clip: true
                        model: SystemTray.items

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 52
                            radius: 10
                            color: "#1b314a"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 8

                                Item {
                                    width: 25
                                    height: 25
                                    anchors.verticalCenter: parent.verticalCenter

                                    Image {
                                        id: trayAppIcon
                                        anchors.fill: parent
                                        sourceSize.width: 32
                                        sourceSize.height: 32
                                        source: modelData.icon || ""
                                        fillMode: Image.PreserveAspectFit
                                        visible: status === Image.Ready
                                    }

                                    Icon {
                                        anchors.fill: parent
                                        visible: trayAppIcon.status !== Image.Ready
                                        name: "apps"
                                        iconSize: 20
                                        color: bar.theme.textDim
                                    }
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(58, parent.width - 168)
                                    spacing: 2

                                    Text {
                                        width: parent.width
                                        text: modelData.title || modelData.id || "Background app"
                                        color: bar.theme.text
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 11
                                        font.weight: 500
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        width: parent.width
                                        text: modelData.status === Status.NeedsAttention ? "Needs attention" : "Running in background"
                                        color: bar.theme.textMuted
                                        font.family: bar.theme.fontFamily
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 54
                                    height: 30
                                    radius: 8
                                    color: openTrayAppArea.containsMouse ? "#355477" : "#294361"
                                    Text { anchors.centerIn: parent; text: "Open"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 10; font.weight: 500 }
                                    MouseArea {
                                        id: openTrayAppArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: bar.runTrayAppAction("open", modelData)
                                    }
                                }

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 54
                                    height: 30
                                    radius: 8
                                    color: killTrayAppArea.containsMouse ? "#814453" : "#573344"
                                    Text { anchors.centerIn: parent; text: "Kill"; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 10; font.weight: 500 }
                                    MouseArea {
                                        id: killTrayAppArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: bar.runTrayAppAction("kill", modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // Small system summary, no external monitor window
                Column {
                    visible: bar.popupKind === "system"
                    width: parent.width
                    spacing: 12
                    Text { text: bar.cpuRamText; color: bar.theme.text; font.family: bar.theme.fontFamily; font.pixelSize: 15; font.weight: 500 }
                    Text { text: "Battery " + bar.batteryText + " · " + bar.batteryStatus; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 12 }
                    Text { text: "Workspace " + bar.activeWorkspace; color: bar.theme.textDim; font.family: bar.theme.fontFamily; font.pixelSize: 12 }
                    Rectangle { width: parent.width; height: 1; color: "#35d6e0eb" }
                    Text { text: bar.activeTitle; width: parent.width; color: bar.theme.textMuted; font.family: bar.theme.fontFamily; font.pixelSize: 11; elide: Text.ElideRight }
                }
            }
        }
    }

    IpcHandler {
        target: "bar"
        function debug(): string {
            return JSON.stringify({
                workspace: bar.activeWorkspace,
                title: bar.activeTitle,
                track: ShellState.trackTitle,
                artist: ShellState.trackArtist,
                playing: ShellState.playing,
                cpuRamText: bar.cpuRamText,
                batteryText: bar.batteryText,
                batteryStatus: bar.batteryStatus,
                clockText: bar.clockText,
                popup: bar.popupKind,
                popupProgress: bar.popupProgress,
                wifiEnabled: ShellState.wifiOn,
                wifiNetworks: bar.wifiDevice ? bar.wifiDevice.networks.values.length : 0,
                bluetoothDevices: bar.bluetoothAdapter ? bar.bluetoothAdapter.devices.values.length : 0,
                audioOutputs: bar.audioOutputs.length,
                backgroundApps: SystemTray.items.values.length,
                powerProfile: bar.powerProfile,
                album: ShellState.trackAlbum,
                artUrl: ShellState.trackArtUrl,
                position: bar.mediaPosition,
                positionOffset: bar.mediaPositionOffset,
                length: ShellState.trackLength,
                lyricStatus: bar.lyricStatus,
                lyricIndex: bar.lyricLineIndex,
                lyricCount: bar.lyricLines.length,
                lyricLine: bar.currentLyric
            });
        }
        function popup(kind: string): void { bar.togglePopup(kind, bar.contentItem); }
        function closePopup(): void { bar.closePopup(); }
        function refreshLyrics(): void { bar.refreshLyrics(); }
    }
}
