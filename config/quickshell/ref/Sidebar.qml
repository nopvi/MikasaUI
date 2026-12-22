import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications

PanelWindow {
    id: root

    required property var theme

    property bool open: false
    property real panelOffset: open ? 0 : 1
    property var notifications: []
    property string pendingCaptureAction: ""
    readonly property string currentAudioMode: ShellState.recordingActive ? ShellState.recordingAudio : ShellState.recordAudioMode

    function setVolume(v: real): void {
        const clamped = Math.max(0, Math.min(1, v));
        ShellState.volume = clamped;
        volDebounce.restart();
    }

    function setBrightness(v: real): void {
        const clamped = Math.max(0.01, Math.min(1, v));
        ShellState.brightness = clamped;
        ShellState.flashlightOn = false;
        brightDebounce.restart();
    }

    function toggleFlashlight(): void {
        if (ShellState.flashlightOn) {
            ShellState.flashlightOn = false;
            setBrightness(ShellState.flashlightSavedBrightness);
        } else {
            ShellState.flashlightSavedBrightness = ShellState.brightness;
            ShellState.flashlightOn = true;
            setBrightness(1);
            ShellState.flashlightOn = true;
        }
    }

    function clearNotifications(): void {
        for (let i = 0; i < root.notifications.length; ++i)
            root.notifications[i].dismiss();
        root.notifications = [];
        ShellState.notificationCount = 0;
    }

    function toggleDnd(): void {
        ShellState.dnd = !ShellState.dnd;
        if (ShellState.dnd && root.notifications.length > 0)
            root.clearNotifications();
    }

    function queueCaptureAction(action: string): void {
        root.pendingCaptureAction = action;
        root.open = false;
        captureDelay.restart();
    }

    Timer {
        id: captureDelay
        interval: 360
        repeat: false
        onTriggered: {
            const action = root.pendingCaptureAction;
            root.pendingCaptureAction = "";
            if (action === "shot-full")
                ShellState.takeScreenshot(false);
            else if (action === "shot-region")
                ShellState.takeScreenshot(true);
            else if (action === "record")
                ShellState.startRecording();
        }
    }

    // Read current volume once per second (PipeWire node binding is unreliable here)
    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: volReader.running = true
    }

    Process {
        id: volReader

        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/Volume:\s*([0-9.]+)/);
                if (m) {
                    const v = parseFloat(m[1]);
                    if (!isNaN(v) && !volDebounce.running)
                        ShellState.volume = Math.max(0, Math.min(1, v));
                    ShellState.muted = /\[MUTED\]/.test(text);
                }
            }
        }
    }

    Timer {
        id: volDebounce

        interval: 80
        onTriggered: {
            volSetter.command = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (ShellState.volume * 100).toFixed(0) + "%"];
            volSetter.running = true;
        }
    }

    Process {
        id: volSetter

        command: ["true"]
        running: false
    }

    Timer {
        id: brightDebounce

        interval: 80
        onTriggered: {
            brightSetter.command = ["brightnessctl", "set", Math.round(ShellState.brightness * 100) + "%"];
            brightSetter.running = true;
        }
    }

    Process {
        id: brightSetter

        command: ["true"]
        running: false
    }

    Process {
        id: brightReader

        command: ["sh", "-c", "brightnessctl -m | cut -d, -f4 | tr -d '%'"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseFloat(text.trim());
                if (!isNaN(v) && !brightDebounce.running)
                    ShellState.brightness = Math.max(0.01, Math.min(1, v / 100));
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!brightDebounce.running)
                brightReader.running = true;
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: deviceReader.running = true
    }

    Process {
        id: deviceReader

        command: ["sh", "-c", "wifi=$(nmcli radio wifi 2>/dev/null); bt=$(bluetoothctl show 2>/dev/null | sed -n 's/^[[:space:]]*Powered: \\([a-z]*\\)$/\\1/p' | head -1); profile=$(powerprofilesctl get 2>/dev/null); printf '%s|%s|%s' \"$wifi\" \"$bt\" \"$profile\""]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const fields = text.trim().split("|");
                if (fields.length >= 3) {
                    ShellState.wifiOn = fields[0] === "enabled";
                    ShellState.bluetoothOn = fields[1] === "yes";
                    ShellState.powerSaverOn = fields[2] === "power-saver";
                }
            }
        }
    }

    function toggle(): void {
        root.open = !root.open;
    }

    Behavior on panelOffset {
        NumberAnimation {
            duration: root.open ? 430 : 280
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1]
        }
    }

    screen: Quickshell.screens[0]
    anchors.top: true
    anchors.right: true
    margins.top: theme.sidebarTop
    margins.right: theme.sidebarRight
    implicitWidth: theme.sidebarWidth
    implicitHeight: theme.sidebarHeight
    exclusiveZone: 0
    color: "transparent"
    visible: root.panelOffset < 1
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "ref-sidebar"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    IpcHandler {
        target: "sidebar"
        function toggle(): void { root.toggle(); }
        function open(): void { root.open = true; }
        function close(): void { root.open = false; }
        function clear(): void { root.clearNotifications(); }
        function toggleDnd(): void { root.toggleDnd(); }
        function debug(): string {
            return JSON.stringify({
                volume: ShellState.volume,
                brightness: ShellState.brightness,
                muted: ShellState.muted,
                wifi: ShellState.wifiOn,
                bluetooth: ShellState.bluetoothOn,
                powerSaver: ShellState.powerSaverOn,
                dnd: ShellState.dnd,
                notifications: root.notifications.length
            });
        }
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: (notification) => {
            notification.tracked = true;
            if (!ShellState.dnd) {
                root.notifications = [notification, ...root.notifications];
                ShellState.notificationCount = root.notifications.length;
            }
        }
    }

    Rectangle {
        id: panel

        width: parent.width
        height: parent.height
        x: root.panelOffset * 24
        opacity: Math.max(0, Math.min(1, 1 - root.panelOffset))
        scale: 0.985 + 0.015 * (1 - root.panelOffset)
        transformOrigin: Item.TopRight
        enabled: root.open
        radius: 22
        color: root.theme.panelBg
        border.width: 1
        border.color: root.theme.panelBorder
        clip: true

        // ------------------- Quick toggles -------------------
        Row {
            id: toggleRow

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 26
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            height: 44
            spacing: 8

            Repeater {
                model: [
                    { "icon": "wifi", "on": ShellState.wifiOn, "key": "wifi" },
                    { "icon": "bluetooth", "on": ShellState.bluetoothOn, "key": "bt" },
                    { "icon": "flashlight_on", "on": ShellState.flashlightOn, "key": "flash" },
                    { "icon": "energy_savings_leaf", "on": ShellState.powerSaverOn, "key": "eco" },
                    { "icon": "settings", "on": ShellState.settingsOpen, "key": "settings" }
                ]

                Rectangle {
                    required property var modelData
                    required property int index

                    width: (toggleRow.width - toggleRow.spacing * 4) / 5
                    height: toggleRow.height
                    radius: 13
                    color: modelData.on ? root.theme.toggleActive : root.theme.toggleInactive

                    Icon {
                        anchors.centerIn: parent
                        name: modelData.icon
                        iconSize: 21
                        color: root.theme.toggleIcon
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            switch (modelData.key) {
                            case "wifi": ShellState.toggleWifi(); break;
                            case "bt": ShellState.toggleBluetooth(); break;
                            case "flash": root.toggleFlashlight(); break;
                            case "eco": ShellState.togglePowerSaver(); break;
                            case "settings": root.open = false; ShellState.settingsOpen = true; break;
                            }
                        }
                    }
                }
            }
        }

        // ------------------- Media -------------------
        Item {
            id: mediaRow

            anchors.top: toggleRow.bottom
            anchors.topMargin: 35
            anchors.left: parent.left
            anchors.right: parent.right
            height: 188

            Icon {
                id: leftArrow

                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: mediaCard.verticalCenter
                name: "chevron_left"
                iconSize: 26
                color: root.theme.text
                opacity: 0.5
            }

            Icon {
                id: rightArrow

                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: mediaCard.verticalCenter
                name: "chevron_right"
                iconSize: 26
                color: root.theme.text
                opacity: 0.5
            }

            Rectangle {
                id: mediaCard

                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: 278
                height: 148
                radius: 14
                color: root.theme.mediaCard

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 7
                    radius: 13
                    clip: true
                    color: root.theme.mediaInner

                    Image {
                        anchors.fill: parent
                        source: ShellState.trackArtUrl || Qt.resolvedUrl("assets/cover_blur.jpg")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blur: 1.0
                            blurMax: 48
                            saturation: 0.05
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "#2b0d1c2e"
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.topMargin: 14
                        anchors.top: parent.top
                        spacing: 12

                        Rectangle {
                            width: 52
                            height: 52
                            radius: 12
                            clip: true
                            Image {
                                anchors.fill: parent
                                source: Qt.resolvedUrl("assets/cover.jpg")
                                fillMode: Image.PreserveAspectCrop
                            }
                            Image {
                                anchors.fill: parent
                                source: ShellState.trackArtUrl || ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                visible: status === Image.Ready
                            }
                        }

                        Column {
                            spacing: 2
                            Text {
                                text: ShellState.trackTitle || "Nothing playing"
                                color: "#f6f7f9"
                                font.family: root.theme.fontFamily
                                font.pixelSize: 16
                                font.weight: 500
                            }
                            Text {
                                text: ShellState.trackArtist || "No active player"
                                width: 150
                                elide: Text.ElideRight
                                color: "#eef0f4"
                                opacity: 0.92
                                font.family: root.theme.fontFamily
                                font.pixelSize: 13
                                font.weight: 400
                            }
                        }
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 14
                        spacing: 22

                        Item {
                            width: 24; height: 26
                            Icon { anchors.fill: parent; name: "shuffle"; iconSize: 15; color: ShellState.shuffleOn ? "#f2f5fa" : "#243142"; opacity: 0.8 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleShuffle() }
                        }
                        Item {
                            width: 24; height: 26
                            Icon { anchors.fill: parent; name: "skip_previous"; iconSize: 17; color: "#243142"; opacity: 0.8 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.previousTrack() }
                        }
                        Item {
                            width: 24; height: 26
                            Icon { anchors.fill: parent; name: ShellState.playing ? "pause" : "play_arrow"; iconSize: 19; color: "#243142"; opacity: 0.9 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.togglePlayback() }
                        }
                        Item {
                            width: 24; height: 26
                            Icon { anchors.fill: parent; name: "skip_next"; iconSize: 17; color: "#243142"; opacity: 0.8 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.nextTrack() }
                        }
                        Item {
                            width: 24; height: 26
                            Icon { anchors.fill: parent; name: "repeat"; iconSize: 15; color: ShellState.repeatOn ? "#f2f5fa" : "#243142"; opacity: 0.8 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleRepeat() }
                        }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                spacing: 7

                Rectangle { width: 8; height: 8; radius: 4; color: root.theme.text }
                Rectangle { width: 6; height: 6; radius: 3; color: root.theme.text; opacity: 0.35 }
            }
        }

        // ------------------- Sliders -------------------
        Column {
            id: sliders

            anchors.top: mediaRow.bottom
            anchors.topMargin: 18
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 0
            anchors.rightMargin: 0
            spacing: 12

            // ---------- Volume ----------
            Item {
                id: volRow

                width: sliders.width
                height: 28

                Icon {
                    anchors.left: parent.left
                    anchors.leftMargin: 15
                    anchors.verticalCenter: parent.verticalCenter
                    name: "volume_up"
                    iconSize: 22
                    color: root.theme.text
                }

                Icon {
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    name: "speaker_group"
                    iconSize: 22
                    color: root.theme.text
                }

                Item {
                    id: volTrack

                    x: 75
                    width: 242
                    height: 28
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 8
                        radius: 4
                        color: root.theme.sliderRest
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: volKnob.x + volKnob.width / 2
                        height: 8
                        radius: 4
                        color: root.theme.sliderFill
                    }

                    Rectangle {
                        id: volKnob

                        width: 26
                        height: 26
                        radius: 13
                        y: (volTrack.height - height) / 2
                        x: Math.max(-width / 2 + 4, Math.min(volTrack.width - width / 2 - 4, ShellState.volume * volTrack.width - width / 2))
                        color: root.theme.sliderKnob
                        border.width: 1
                        border.color: "#aab4c0"

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            drag.target: parent
                            drag.axis: Drag.XAxis
                            drag.minimumX: -parent.width / 2 + 4
                            drag.maximumX: volTrack.width - parent.width / 2 - 4
                            drag.onActiveChanged: {
                                if (!drag.active) {
                                    root.setVolume((parent.x + parent.width / 2) / volTrack.width);
                                    parent.x = Qt.binding(() => Math.max(-parent.width / 2 + 4, Math.min(volTrack.width - parent.width / 2 - 4, ShellState.volume * volTrack.width - parent.width / 2)));
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.topMargin: -4
                        anchors.bottomMargin: -4
                        cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => root.setVolume(Math.max(0, Math.min(1, mouse.x / width)))
                        onPositionChanged: mouse => {
                            if (pressed)
                                root.setVolume(Math.max(0, Math.min(1, mouse.x / width)));
                        }
                    }
                }
            }

            // ---------- Brightness ----------
            Item {
                id: brightRow

                width: sliders.width
                height: 28

                Icon {
                    anchors.left: parent.left
                    anchors.leftMargin: 15
                    anchors.verticalCenter: parent.verticalCenter
                    name: "brightness_6"
                    iconSize: 22
                    color: root.theme.text
                }

                Item {
                    id: brightTrack

                    x: 75
                    width: 302
                    height: 28
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 8
                        radius: 4
                        color: root.theme.sliderRest
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: brightKnob.x + brightKnob.width / 2
                        height: 8
                        radius: 4
                        color: root.theme.sliderFill
                    }

                    Rectangle {
                        id: brightKnob

                        width: 26
                        height: 26
                        radius: 13
                        y: (brightTrack.height - height) / 2
                        x: Math.max(-width / 2 + 4, Math.min(brightTrack.width - width / 2 - 4, ShellState.brightness * brightTrack.width - width / 2))
                        color: root.theme.sliderKnob
                        border.width: 1
                        border.color: "#aab4c0"

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            drag.target: parent
                            drag.axis: Drag.XAxis
                            drag.minimumX: -parent.width / 2 + 4
                            drag.maximumX: brightTrack.width - parent.width / 2 - 4
                            drag.onActiveChanged: {
                                if (!drag.active) {
                                    root.setBrightness((parent.x + parent.width / 2) / brightTrack.width);
                                    parent.x = Qt.binding(() => Math.max(-parent.width / 2 + 4, Math.min(brightTrack.width - parent.width / 2 - 4, ShellState.brightness * brightTrack.width - parent.width / 2)));
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.topMargin: -4
                        anchors.bottomMargin: -4
                        cursorShape: Qt.PointingHandCursor
                        onPressed: mouse => root.setBrightness(Math.max(0, Math.min(1, mouse.x / width)))
                        onPositionChanged: mouse => {
                            if (pressed)
                                root.setBrightness(Math.max(0, Math.min(1, mouse.x / width)));
                        }
                    }
                }
            }
        }

        // ------------------- Capture -------------------
        Row {
            id: captureRow

            anchors.top: sliders.bottom
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            height: 36
            spacing: 8

            Rectangle {
                id: screenshotButton

                width: (captureRow.width - captureRow.spacing) / 2
                height: captureRow.height
                radius: 12
                color: shotMouse.containsMouse ? "#2a4568" : root.theme.mediaCard
                border.width: 1
                border.color: root.theme.panelBorder

                Row {
                    anchors.centerIn: parent
                    spacing: 7

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: "photo_camera"
                        iconSize: 17
                        color: root.theme.text
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Screenshot"
                        color: root.theme.text
                        font.family: root.theme.fontFamily
                        font.pixelSize: 13
                        font.weight: 500
                    }
                }

                MouseArea {
                    id: shotMouse

                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => root.queueCaptureAction(mouse.button === Qt.RightButton ? "shot-region" : "shot-full")
                }
            }

            Rectangle {
                id: recordButton

                width: (captureRow.width - captureRow.spacing) / 2
                height: captureRow.height
                radius: 12
                color: ShellState.recordingActive
                    ? (recordMouse.containsMouse ? "#c95566" : "#ad4254")
                    : (recordMouse.containsMouse ? "#2a4568" : root.theme.mediaCard)
                border.width: 1
                border.color: ShellState.recordingActive ? "#88f0a0b0" : root.theme.panelBorder

                Row {
                    anchors.centerIn: parent
                    spacing: 7

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: ShellState.recordingActive ? "stop_circle" : "videocam"
                        iconSize: 18
                        color: ShellState.recordingActive ? "#ffffff" : root.theme.text
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: ShellState.recordingActive ? "Stop" : "Record"
                        color: ShellState.recordingActive ? "#ffffff" : root.theme.text
                        font.family: root.theme.fontFamily
                        font.pixelSize: 13
                        font.weight: ShellState.recordingActive ? 600 : 500
                    }
                }

                MouseArea {
                    id: recordMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (ShellState.recordingActive)
                            ShellState.stopRecording();
                        else
                            root.queueCaptureAction("record");
                    }
                }
            }
        }

        Row {
            id: audioRow

            anchors.top: captureRow.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            height: 30
            spacing: 6

            Repeater {
                model: [
                    { "key": "mute", "label": "Mute" },
                    { "key": "sound", "label": "System" },
                    { "key": "mic", "label": "Mic" },
                    { "key": "both", "label": "System+Mic" }
                ]

                Rectangle {
                    required property var modelData
                    readonly property bool selected: root.currentAudioMode === modelData.key

                    width: (audioRow.width - audioRow.spacing * 3) / 4
                    height: audioRow.height
                    radius: 10
                    color: selected ? root.theme.toggleActive : root.theme.mediaCard
                    opacity: ShellState.recordingActive && !selected ? 0.45 : 1
                    border.width: 1
                    border.color: selected ? "#77c7d9f5" : root.theme.panelBorder

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        color: selected ? "#ffffff" : root.theme.textDim
                        font.family: root.theme.fontFamily
                        font.pixelSize: modelData.key === "both" ? 10 : 11
                        font.weight: selected ? 600 : 500
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: ShellState.recordingActive ? Qt.ArrowCursor : Qt.PointingHandCursor
                        enabled: !ShellState.recordingActive
                        onClicked: ShellState.setRecordAudioMode(modelData.key)
                    }
                }
            }
        }

        // ------------------- Do Not Disturb -------------------
        Item {
            id: dndRow

            anchors.top: audioRow.bottom
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            height: 34

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Do Not Disturb"
                color: root.theme.text
                font.family: root.theme.fontFamily
                font.pixelSize: 17
                font.weight: 600
            }

            Rectangle {
                id: dndSwitch

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 46
                height: 26
                radius: 13
                color: ShellState.dnd ? "#9db9ef" : root.theme.switchTrack

                Rectangle {
                    width: 20
                    height: 20
                    radius: 10
                    y: 3
                    x: ShellState.dnd ? parent.width - width - 3 : 3
                    color: ShellState.dnd ? "#ffffff" : root.theme.switchKnobOff
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (mouse.button === Qt.RightButton) {
                            root.clearNotifications();
                        } else {
                            root.toggleDnd();
                        }
                    }
                }
            }
        }

        // ------------------- Notifications header -------------------
        Item {
            id: notifHeader

            anchors.top: dndRow.bottom
            anchors.topMargin: 25
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            height: 30

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Notifications Center"
                color: root.theme.text
                font.family: root.theme.fontFamily
                font.pixelSize: 19
                font.weight: 600
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                height: 22
                radius: 11
                color: root.theme.badge

                Icon {
                    anchors.centerIn: parent
                    name: ShellState.dnd ? "notifications_off" : "notifications"
                    iconSize: 14
                    color: "#ffffff"
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (mouse.button === Qt.RightButton) {
                            root.clearNotifications();
                        } else {
                            root.toggleDnd();
                        }
                    }
                }
            }
        }

        // ------------------- Notifications body -------------------
        Item {
            id: notifBody

            anchors.top: notifHeader.bottom
            anchors.topMargin: 6
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            anchors.bottomMargin: 18

            Column {
                visible: root.notifications.length === 0
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 0
                spacing: 18

                Item {
                    width: 124
                    height: 118

                    Icon {
                        anchors.centerIn: parent
                        name: "chat_bubble"
                        iconSize: 110
                        filled: false
                        color: "#9aa6b8"
                    }

                    Icon {
                        x: 2
                        y: -4
                        name: "error"
                        iconSize: 40
                        color: "#9aa6b8"
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No Notifications"
                    color: "#9aa6b8"
                    font.family: root.theme.fontFamily
                    font.pixelSize: 15
                }
            }

            ListView {
                visible: root.notifications.length > 0
                anchors.fill: parent
                spacing: 8
                clip: true
                model: root.notifications

                delegate: Rectangle {
                    required property var modelData

                    width: ListView.view.width
                    height: Math.max(56, content.implicitHeight + 20)
                    radius: 12
                    color: "#22344d"

                    Column {
                        id: content
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 12
                        spacing: 3
                        Text {
                            text: modelData.summary || modelData.appName || "Notification"
                            color: root.theme.text
                            font.family: root.theme.fontFamily
                            font.pixelSize: 14
                            font.weight: 600
                            width: parent.width
                            elide: Text.ElideRight
                        }
                        Text {
                            text: modelData.body || ""
                            color: root.theme.textDim
                            font.family: root.theme.fontFamily
                            font.pixelSize: 12
                            width: parent.width
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            modelData.dismiss();
                            root.notifications = root.notifications.filter(n => n.id !== modelData.id);
                            ShellState.notificationCount = root.notifications.length;
                        }
                    }
                }
            }
        }
    }
}
