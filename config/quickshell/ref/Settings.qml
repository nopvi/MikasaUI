import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth

PanelWindow {
    id: root

    required property var theme

    readonly property var wifiDevice: {
        const devices = Networking.devices ? Networking.devices.values : [];
        for (let i = 0; i < devices.length; ++i) {
            if (devices[i].type === DeviceType.Wifi)
                return devices[i];
        }
        return null;
    }
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property var connectedWifi: {
        const networks = root.wifiDevice && root.wifiDevice.networks ? root.wifiDevice.networks.values : [];
        for (let i = 0; i < networks.length; ++i) {
            if (networks[i].connected)
                return networks[i];
        }
        return null;
    }
    readonly property var navigation: [
        { key: "network", title: "Network", subtitle: "Wi-Fi and connections", icon: "wifi" },
        { key: "bluetooth", title: "Bluetooth", subtitle: "Devices and pairing", icon: "bluetooth" },
        { key: "personalization", title: "Personalization", subtitle: "Wallpaper and colours", icon: "palette" },
        { key: "sound", title: "Sound", subtitle: "Volume and output", icon: "volume_up" },
        { key: "power", title: "Power", subtitle: "Brightness and profile", icon: "bolt" },
        { key: "shell", title: "Shell", subtitle: "Notifications and capture", icon: "tune" },
        { key: "about", title: "About", subtitle: "Version and system info", icon: "info" }
    ]
    property string page: "network"
    property real panelProgress: ShellState.settingsOpen ? 1 : 0
    property var audioOutputs: []
    property string defaultAudioOutput: ""
    property string powerProfile: "balanced"
    property string hyprlandVersion: "Reading system information…"
    property string quickshellVersion: "Reading system information…"
    property string kernelVersion: ""
    property var pendingNetwork: null
    property string wifiPassword: ""
    property string wifiError: ""
    property bool wallpaperPickerOpen: false
    property url wallpaperFolder: "file://" + root.picturesDir
    property string picturesDir: ShellState.homeDir + "/Pictures"
    readonly property string defaultWallpaperDir: {
        const path = ShellState.defaultWallpaperPath;
        return path.substring(0, path.lastIndexOf("/"));
    }
    readonly property string kuuraWallpaperDir: root.defaultWallpaperDir + "/wallpapers"
    readonly property var wallpaperLocations: [
        { label: "Pictures", url: "file://" + root.picturesDir },
        { label: "Wallpapers", url: "file://" + ShellState.homeDir + "/Pictures/wallpapers" },
        { label: "Home", url: "file://" + ShellState.homeDir },
        { label: "MikasaUI", url: root.defaultWallpaperDir },
        { label: "Kuura 4K", url: root.kuuraWallpaperDir }
    ]

    function pageTitle(key: string): string {
        for (let i = 0; i < root.navigation.length; ++i) {
            if (root.navigation[i].key === key)
                return root.navigation[i].title;
        }
        return "Settings";
    }

    function refreshPageData(): void {
        if (root.wifiDevice && ShellState.wifiOn)
            root.wifiDevice.scannerEnabled = true;
        if (root.bluetoothAdapter && ShellState.bluetoothOn)
            root.bluetoothAdapter.discovering = true;
        audioReader.running = true;
        powerProfileReader.running = true;
        aboutReader.running = true;
    }

    function toggleWifi(): void {
        ShellState.toggleWifi();
        if (ShellState.wifiOn && root.wifiDevice)
            root.wifiDevice.scannerEnabled = true;
    }

    function connectNetwork(network: var): void {
        root.wifiError = "";
        if (network.connected)
            return;
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
        } else {
            root.pendingNetwork = network;
            root.wifiPassword = "";
        }
    }

    function connectWithPassword(): void {
        if (!root.pendingNetwork || root.wifiPassword.length === 0)
            return;
        root.wifiError = "";
        root.pendingNetwork.connectWithPsk(root.wifiPassword);
        root.pendingNetwork = null;
        root.wifiPassword = "";
    }

    function setVolume(value: real): void {
        ShellState.volume = Math.max(0, Math.min(1, value));
        volumeDebounce.restart();
    }

    function setBrightness(value: real): void {
        ShellState.brightness = Math.max(0.01, Math.min(1, value));
        brightnessDebounce.restart();
    }

    function setPowerProfile(profile: string): void {
        root.powerProfile = profile;
        ShellState.powerSaverOn = profile === "power-saver";
        Quickshell.execDetached(["powerprofilesctl", "set", profile]);
    }

    function applyWallpaper(url: url): void {
        ShellState.setWallpaper(url.toString());
        root.wallpaperPickerOpen = false;
    }

    function wallpaperUrl(path: string): string {
        return path.indexOf("file://") === 0 ? path : "file://" + path;
    }

    function openWallpaperPicker(): void {
        root.wallpaperFolder = root.kuuraWallpaperDir;
        root.wallpaperPickerOpen = true;
    }

    function resetSettings(): void {
        ShellState.resetWallpaper();
        ShellState.setAccentName("blue");
        ShellState.setRecordAudioMode("mute");
        ShellState.dnd = false;
    }

    screen: Quickshell.screens[0]
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitWidth: screen.width
    implicitHeight: screen.height
    visible: root.panelProgress > 0.001
    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ref-settings"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    Behavior on panelProgress {
        NumberAnimation {
            duration: ShellState.settingsOpen ? 330 : 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1]
        }
    }

    onVisibleChanged: {
        if (visible)
            refreshPageData();
        else {
            root.pendingNetwork = null;
            root.wallpaperPickerOpen = false;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#c9091422"
        opacity: root.panelProgress

        MouseArea {
            anchors.fill: parent
            onClicked: ShellState.settingsOpen = false
        }
    }

    Rectangle {
        id: settingsCard

        anchors.centerIn: parent
        width: Math.min(1120, parent.width - 48)
        height: Math.min(760, parent.height - 48)
        radius: 26
        color: "#f0132236"
        border.width: 1
        border.color: root.theme.panelBorder
        opacity: root.panelProgress
        scale: 0.96 + 0.04 * root.panelProgress
        transformOrigin: Item.Center
        clip: true

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => mouse.accepted = true
        }

        Rectangle {
            id: navigationRail

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: 252
            color: "#a90a1424"

            Column {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 16
                anchors.topMargin: 24
                anchors.bottomMargin: 82
                spacing: 8

                Row {
                    width: parent.width
                    height: 44
                    spacing: 11

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 14
                        color: root.theme.toggleActive
                        Icon { anchors.fill: parent; name: "settings"; iconSize: 22; color: "#ffffff" }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text { text: "MikasaUI"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 17; font.weight: 600 }
                        Text { text: "System settings"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: root.theme.panelBorder }

                Repeater {
                    model: root.navigation

                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 54
                        radius: 13
                        color: root.page === modelData.key ? "#344866" : navMouse.containsMouse ? "#1e3048" : "transparent"

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 11

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: modelData.icon
                                iconSize: 19
                                color: root.page === modelData.key ? root.theme.accent : root.theme.textDim
                            }

                            Column {
                                width: parent.width - 42
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Text { width: parent.width; text: modelData.title; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 12; font.weight: 600; elide: Text.ElideRight }
                                Text { width: parent.width; text: modelData.subtitle; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9; elide: Text.ElideRight }
                            }
                        }

                        MouseArea {
                            id: navMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.page = modelData.key
                        }
                    }
                }

            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 20
                anchors.rightMargin: 16
                anchors.bottomMargin: 18
                spacing: 8
                Rectangle { width: parent.width; height: 1; color: root.theme.panelBorder }
                Column {
                    spacing: 3
                    Text { text: "MIKASAUI " + ShellState.appVersion; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 600 }
                    Text { text: "Preferences save automatically"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9 }
                }
            }
        }

        Item {
            id: mainContent
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.left: navigationRail.right

            Column {
                id: pageHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 30
                anchors.rightMargin: 28
                anchors.topMargin: 26
                spacing: 5

                Text {
                    text: root.pageTitle(root.page)
                    color: root.theme.text
                    font.family: root.theme.fontFamily
                    font.pixelSize: 25
                    font.weight: 600
                }
                Text {
                    text: root.page === "network" ? "Manage wireless connectivity and saved networks."
                        : root.page === "bluetooth" ? "Pair and manage nearby Bluetooth devices."
                        : root.page === "personalization" ? "Choose a wallpaper and tune the MikasaUI accent colour."
                        : root.page === "sound" ? "Adjust desktop volume and select an output device."
                        : root.page === "power" ? "Control screen brightness and the system power profile."
                        : root.page === "shell" ? "Configure notifications, capture defaults and shell actions."
                        : "MikasaUI build details and desktop environment information."
                    color: root.theme.textMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                }
            }

            Rectangle {
                id: closeButton
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 24
                anchors.rightMargin: 26
                width: 38
                height: 38
                radius: 13
                color: closeMouse.containsMouse ? "#334863" : "#1b2d43"
                Icon { anchors.fill: parent; name: "close"; iconSize: 18; color: root.theme.textDim }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.settingsOpen = false }
            }

            Item {
                id: pageHost
                anchors.top: pageHeader.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.topMargin: 23
                anchors.leftMargin: 30
                anchors.rightMargin: 30
                anchors.bottomMargin: 28

                // Network
                Item {
                    anchors.fill: parent
                    visible: root.page === "network"

                    Rectangle {
                        id: wifiCard
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 94
                        radius: 17
                        color: "#1b2d43"
                        border.width: 1
                        border.color: root.theme.panelBorder

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 19
                            anchors.rightMargin: 18
                            spacing: 13

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 46
                                height: 46
                                radius: 15
                                color: ShellState.wifiOn ? root.theme.toggleActive : "#26384d"
                                Icon { anchors.fill: parent; name: ShellState.wifiOn ? "wifi" : "wifi_off"; iconSize: 22; color: root.theme.text }
                            }

                            Column {
                                width: parent.width - 130
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text { text: "Wi-Fi"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 15; font.weight: 600 }
                                Text {
                                    width: parent.width
                                    text: !ShellState.wifiOn ? "Wireless networking is turned off"
                                        : root.connectedWifi ? "Connected · " + root.connectedWifi.name
                                        : root.wifiDevice ? "Available networks · " + root.wifiDevice.networks.values.length
                                        : "No wireless adapter found"
                                    color: root.theme.textMuted
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 53
                                height: 30
                                radius: 15
                                color: ShellState.wifiOn ? root.theme.accent : "#586577"
                                Rectangle { width: 22; height: 22; radius: 11; y: 4; x: ShellState.wifiOn ? parent.width - width - 4 : 4; color: "#f5f7fb" }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggleWifi() }
                            }
                        }
                    }

                    Row {
                        id: networkHeader
                        anchors.top: wifiCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 17
                        height: 30
                        spacing: 9
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Available networks"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: root.wifiDevice ? String(root.wifiDevice.networks.values.length) : "0"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                        Item { width: parent.width - 180; height: 1 }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 32; height: 30; radius: 10; color: refreshWifiMouse.containsMouse ? "#2d4562" : "#1b2d43"
                            Icon { anchors.fill: parent; name: "refresh"; iconSize: 17; color: root.theme.textDim }
                            MouseArea { id: refreshWifiMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (root.wifiDevice) root.wifiDevice.scannerEnabled = true; } }
                        }
                    }

                    Text {
                        anchors.top: networkHeader.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 18
                        visible: !root.wifiDevice || !ShellState.wifiOn || root.wifiDevice.networks.values.length === 0
                        text: !ShellState.wifiOn ? "Turn on Wi-Fi to scan for nearby networks."
                            : !root.wifiDevice ? "No Wi-Fi adapter is available on this device."
                            : "Scanning for nearby networks…"
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                    }

                    ListView {
                        anchors.top: networkHeader.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 8
                        clip: true
                        spacing: 7
                        model: root.wifiDevice && ShellState.wifiOn ? root.wifiDevice.networks : null

                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 58
                            radius: 13
                            color: networkMouse.containsMouse ? "#263b55" : "#18283c"
                            border.width: modelData.connected ? 1 : 0
                            border.color: root.theme.panelBorder

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 13
                                spacing: 11
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.connected ? "wifi" : modelData.security === WifiSecurityType.Open ? "wifi" : "wifi_lock"; iconSize: 19; color: modelData.connected ? root.theme.accent : root.theme.textDim }
                                Column {
                                    width: parent.width - 100
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Text { width: parent.width; text: modelData.name || "Unnamed network"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 12; font.weight: modelData.connected ? 600 : 500; elide: Text.ElideRight }
                                    Text { text: modelData.connected ? "Connected" : modelData.known ? "Saved · " + Math.round(modelData.signalStrength * 100) + "% signal" : Math.round(modelData.signalStrength * 100) + "% signal"; color: modelData.connected ? root.theme.accent : root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                                }
                                Item { width: 1; height: 1 }
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.connected ? "check_circle" : "chevron_right"; iconSize: 18; color: modelData.connected ? root.theme.accent : root.theme.textMuted }
                            }
                            MouseArea { id: networkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !modelData.connected; onClicked: root.connectNetwork(modelData) }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: root.pendingNetwork !== null
                        color: "#b90a1422"
                        radius: 14

                        MouseArea { anchors.fill: parent; onClicked: root.pendingNetwork = null }

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(390, parent.width - 30)
                            height: passwordColumn.implicitHeight + 38
                            radius: 18
                            color: "#f01c2d44"
                            border.width: 1
                            border.color: root.theme.panelBorder

                            Column {
                                id: passwordColumn
                                anchors.fill: parent
                                anchors.margins: 20
                                spacing: 12

                                Text { text: "Connect to network"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 17; font.weight: 600 }
                                Text { width: parent.width; text: root.pendingNetwork ? root.pendingNetwork.name : ""; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 12; elide: Text.ElideRight }
                                TextField {
                                    id: networkPasswordField
                                    width: parent.width
                                    placeholderText: "Password"
                                    placeholderTextColor: root.theme.textMuted
                                    echoMode: TextInput.Password
                                    text: root.wifiPassword
                                    color: root.theme.text
                                    font.family: root.theme.fontFamily
                                    onTextChanged: root.wifiPassword = text
                                    onAccepted: root.connectWithPassword()
                                    background: Rectangle { radius: 10; color: "#17283d"; border.width: 1; border.color: root.theme.panelBorder }
                                }
                                Text { visible: root.wifiError.length > 0; text: root.wifiError; color: "#ff9b9f"; font.family: root.theme.fontFamily; font.pixelSize: 10; wrapMode: Text.Wrap }
                                Row {
                                    anchors.right: parent.right
                                    spacing: 8
                                    Rectangle {
                                        width: 88; height: 36; radius: 11; color: "#263b55"
                                        Text { anchors.centerIn: parent; text: "Cancel"; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.pendingNetwork = null }
                                    }
                                    Rectangle {
                                        width: 104; height: 36; radius: 11; color: root.theme.toggleActive
                                        Text { anchors.centerIn: parent; text: "Connect"; color: "#ffffff"; font.family: root.theme.fontFamily; font.pixelSize: 11; font.weight: 600 }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.connectWithPassword() }
                                    }
                                }
                            }
                        }
                    }
                }

                // Bluetooth
                Item {
                    anchors.fill: parent
                    visible: root.page === "bluetooth"

                    Rectangle {
                        id: bluetoothCard
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 94
                        radius: 17
                        color: "#1b2d43"
                        border.width: 1
                        border.color: root.theme.panelBorder
                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 19
                            anchors.rightMargin: 18
                            spacing: 13
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 46; height: 46; radius: 15; color: ShellState.bluetoothOn ? root.theme.toggleActive : "#26384d"; Icon { anchors.fill: parent; name: "bluetooth"; iconSize: 22; color: root.theme.text } }
                            Column {
                                width: parent.width - 130
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text { text: "Bluetooth"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 15; font.weight: 600 }
                                Text { text: root.bluetoothAdapter ? (ShellState.bluetoothOn ? (root.bluetoothAdapter.discovering ? "Scanning for nearby devices" : "Bluetooth is on") : "Bluetooth is off") : "No Bluetooth adapter found"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 53; height: 30; radius: 15; color: ShellState.bluetoothOn ? root.theme.accent : "#586577"
                                Rectangle { width: 22; height: 22; radius: 11; y: 4; x: ShellState.bluetoothOn ? parent.width - width - 4 : 4; color: "#f5f7fb" }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.toggleBluetooth(); if (ShellState.bluetoothOn && root.bluetoothAdapter) root.bluetoothAdapter.discovering = true; } }
                            }
                        }
                    }

                    Text {
                        anchors.top: bluetoothCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 22
                        visible: !root.bluetoothAdapter || !ShellState.bluetoothOn || root.bluetoothAdapter.devices.values.length === 0
                        text: !root.bluetoothAdapter ? "No Bluetooth adapter is available."
                            : !ShellState.bluetoothOn ? "Turn on Bluetooth to find nearby devices."
                            : "Searching for devices…"
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                    }

                    ListView {
                        anchors.top: bluetoothCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 13
                        spacing: 7
                        clip: true
                        model: root.bluetoothAdapter && ShellState.bluetoothOn ? root.bluetoothAdapter.devices : null
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 61
                            radius: 13
                            color: bluetoothMouse.containsMouse ? "#263b55" : "#18283c"
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 11
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.connected ? "bluetooth_connected" : "bluetooth"; iconSize: 20; color: modelData.connected ? root.theme.accent : root.theme.textDim }
                                Column {
                                    width: parent.width - 130
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3
                                    Text { width: parent.width; text: modelData.name || modelData.deviceName || "Bluetooth device"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 12; font.weight: 500; elide: Text.ElideRight }
                                    Text { text: modelData.connected ? (modelData.batteryAvailable ? "Connected · " + Math.round(modelData.battery * 100) + "% battery" : "Connected") : modelData.paired ? "Paired" : "Not paired"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                                }
                                Item { width: 1; height: 1 }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"; color: root.theme.accent; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 600 }
                            }
                            MouseArea {
                                id: bluetoothMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected) modelData.disconnect();
                                    else if (modelData.paired) modelData.connect();
                                    else modelData.pair();
                                }
                            }
                        }
                    }
                }

                // Personalization
                Item {
                    anchors.fill: parent
                    visible: root.page === "personalization"

                    Rectangle {
                        id: wallpaperPreview
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: Math.min(310, parent.height * 0.52)
                        radius: 19
                        color: "#17283d"
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: ShellState.wallpaperPath
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop { position: 0; color: "#14050a12" }
                                GradientStop { position: 1; color: "#d908111c" }
                            }
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 20
                            spacing: 5
                            Text { text: "Desktop wallpaper"; color: "#ffffff"; font.family: root.theme.fontFamily; font.pixelSize: 18; font.weight: 600 }
                            Text { width: parent.width; text: ShellState.wallpaperPath.replace(/^file:\/\//, ""); color: "#e4eaf3"; font.family: root.theme.fontFamily; font.pixelSize: 10; elide: Text.ElideMiddle }
                        }
                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 16
                            width: 150; height: 39; radius: 12
                            color: chooseWallpaperMouse.containsMouse ? root.theme.accent : root.theme.toggleActive
                            Row {
                                anchors.centerIn: parent
                                spacing: 7
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: "wallpaper"; iconSize: 17; color: "#ffffff" }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Choose image"; color: "#ffffff"; font.family: root.theme.fontFamily; font.pixelSize: 11; font.weight: 600 }
                            }
                            MouseArea { id: chooseWallpaperMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.openWallpaperPicker() }
                        }
                    }

                    Row {
                        id: wallpaperActions
                        anchors.top: wallpaperPreview.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 9
                        height: 34
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Wallpaper also updates the lock screen."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                        Item { width: parent.width - 300; height: 1 }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 125; height: 32; radius: 10; color: resetWallpaperMouse.containsMouse ? "#293e58" : "#1b2d43"
                            Text { anchors.centerIn: parent; text: "Restore default"; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                            MouseArea { id: resetWallpaperMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetWallpaper() }
                        }
                    }

                    Text { anchors.top: wallpaperActions.bottom; anchors.left: parent.left; anchors.topMargin: 20; text: "Accent colour"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }
                    Text { anchors.top: wallpaperActions.bottom; anchors.left: parent.left; anchors.topMargin: 41; text: "Used for active controls and highlights across MikasaUI."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }

                    Row {
                        anchors.top: wallpaperActions.bottom
                        anchors.right: parent.right
                        anchors.topMargin: 18
                        spacing: 9
                        Repeater {
                            model: [
                                { key: "blue", title: "Kuura blue", color: "#719bdd" },
                                { key: "teal", title: "Sea glass", color: "#64cbb7" },
                                { key: "rose", title: "Soft rose", color: "#e58aab" },
                                { key: "amber", title: "Warm amber", color: "#dfb35e" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: 116
                                height: 72
                                radius: 13
                                color: ShellState.accentName === modelData.key ? "#2b405b" : "#192a3e"
                                border.width: ShellState.accentName === modelData.key ? 1 : 0
                                border.color: modelData.color
                                Rectangle { x: 12; y: 12; width: 24; height: 24; radius: 8; color: modelData.color }
                                Text { anchors.left: parent.left; anchors.leftMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; text: modelData.title; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 9; font.weight: 500 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setAccentName(modelData.key) }
                            }
                        }
                    }
                }

                // Sound
                Item {
                    anchors.fill: parent
                    visible: root.page === "sound"

                    Rectangle {
                        id: soundCard
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 160
                        radius: 17
                        color: "#1b2d43"
                        border.width: 1
                        border.color: root.theme.panelBorder

                        Column {
                            anchors.fill: parent
                            anchors.margins: 20
                            spacing: 14
                            Row {
                                width: parent.width
                                height: 28
                                spacing: 9
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: ShellState.muted ? "volume_off" : "volume_up"; iconSize: 19; color: root.theme.accent }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "Output volume"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 14; font.weight: 600 }
                                Item { width: parent.width - 230; height: 1 }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(ShellState.volume * 100) + "%"; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 12 }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 83; height: 31; radius: 10; color: muteSoundMouse.containsMouse ? "#2b415c" : "#22364f"
                                    Text { anchors.centerIn: parent; text: ShellState.muted ? "Unmute" : "Mute"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 500 }
                                    MouseArea { id: muteSoundMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]) }
                                }
                            }
                            Item {
                                id: volumeTrack
                                width: parent.width
                                height: 35
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#4d6076" }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: ShellState.volume * parent.width; height: 6; radius: 3; color: root.theme.sliderFill }
                                Rectangle { x: ShellState.volume * (parent.width - width); anchors.verticalCenter: parent.verticalCenter; width: 19; height: 19; radius: 10; color: "#f3f6fb"; border.width: 2; border.color: root.theme.accent }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: mouse => root.setVolume(mouse.x / width); onPositionChanged: mouse => { if (pressed) root.setVolume(mouse.x / width); } }
                            }
                        }
                    }

                    Text { anchors.top: soundCard.bottom; anchors.left: parent.left; anchors.topMargin: 20; text: "Output devices"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }

                    Text {
                        anchors.top: soundCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 65
                        visible: root.audioOutputs.length === 0
                        text: "No audio outputs were found. Check that PipeWire or PulseAudio is running."
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 11
                        horizontalAlignment: Text.AlignHCenter
                    }

                    ListView {
                        anchors.top: soundCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.topMargin: 49
                        clip: true
                        spacing: 7
                        model: root.audioOutputs
                        delegate: Rectangle {
                            required property var modelData
                            width: ListView.view.width
                            height: 54
                            radius: 13
                            color: modelData.name === root.defaultAudioOutput ? "#263c56" : "#18283c"
                            border.width: modelData.name === root.defaultAudioOutput ? 1 : 0
                            border.color: root.theme.panelBorder
                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 13
                                spacing: 11
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.name === root.defaultAudioOutput ? "volume_up" : "speaker"; iconSize: 18; color: modelData.name === root.defaultAudioOutput ? root.theme.accent : root.theme.textDim }
                                Text { width: parent.width - 70; anchors.verticalCenter: parent.verticalCenter; text: modelData.description || modelData.name; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 11; elide: Text.ElideRight }
                                Item { width: 1; height: 1 }
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.name === root.defaultAudioOutput ? "check_circle" : "chevron_right"; iconSize: 17; color: root.theme.textMuted }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.defaultAudioOutput = modelData.name; Quickshell.execDetached(["pactl", "set-default-sink", modelData.name]); } }
                        }
                    }
                }

                // Power
                Item {
                    anchors.fill: parent
                    visible: root.page === "power"

                    Text { anchors.top: parent.top; anchors.left: parent.left; text: "Power profile"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 14; font.weight: 600 }
                    Text { anchors.top: parent.top; anchors.left: parent.left; anchors.topMargin: 25; text: "Choose how the system balances battery life and performance."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }

                    Row {
                        id: profileRow
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 52
                        spacing: 10
                        Repeater {
                            model: [
                                { key: "power-saver", title: "Power saver", sub: "Longer battery", icon: "energy_savings_leaf" },
                                { key: "balanced", title: "Balanced", sub: "Everyday use", icon: "balance" },
                                { key: "performance", title: "Performance", sub: "Maximum speed", icon: "speed" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: (profileRow.width - profileRow.spacing * 2) / 3
                                height: 106
                                radius: 15
                                color: root.powerProfile === modelData.key ? "#293f5a" : "#192a3e"
                                border.width: root.powerProfile === modelData.key ? 1 : 0
                                border.color: root.theme.panelBorder
                                Column {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 15
                                    anchors.rightMargin: 10
                                    spacing: 6
                                    Icon { name: modelData.icon; iconSize: 20; color: root.powerProfile === modelData.key ? root.theme.accent : root.theme.textDim }
                                    Text { text: modelData.title; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 11; font.weight: 600 }
                                    Text { text: modelData.sub; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9 }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.setPowerProfile(modelData.key) }
                            }
                        }
                    }

                    Rectangle {
                        id: brightnessCard
                        anchors.top: profileRow.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 24
                        height: 132
                        radius: 16
                        color: "#1b2d43"
                        border.width: 1
                        border.color: root.theme.panelBorder
                        Column {
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 10
                            Row {
                                width: parent.width
                                height: 26
                                Icon { anchors.verticalCenter: parent.verticalCenter; name: "brightness_6"; iconSize: 19; color: root.theme.accent }
                                Text { anchors.verticalCenter: parent.verticalCenter; leftPadding: 9; text: "Screen brightness"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }
                                Item { width: parent.width - 240; height: 1 }
                                Text { anchors.verticalCenter: parent.verticalCenter; text: Math.round(ShellState.brightness * 100) + "%"; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                            }
                            Item {
                                id: brightnessTrack
                                width: parent.width
                                height: 33
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#4d6076" }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: ShellState.brightness * parent.width; height: 6; radius: 3; color: root.theme.sliderFill }
                                Rectangle { x: ShellState.brightness * (parent.width - width); anchors.verticalCenter: parent.verticalCenter; width: 19; height: 19; radius: 10; color: "#f3f6fb"; border.width: 2; border.color: root.theme.accent }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onPressed: mouse => root.setBrightness(mouse.x / width); onPositionChanged: mouse => { if (pressed) root.setBrightness(mouse.x / width); } }
                            }
                            Text { text: "Brightness changes use brightnessctl."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9 }
                        }
                    }
                }

                // Shell
                Item {
                    anchors.fill: parent
                    visible: root.page === "shell"

                    Rectangle {
                        id: dndCard
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 90
                        radius: 16
                        color: "#1b2d43"
                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 17
                            anchors.rightMargin: 17
                            spacing: 12
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: ShellState.dnd ? "notifications_off" : "notifications_active"; iconSize: 21; color: root.theme.accent }
                            Column {
                                width: parent.width - 120
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text { text: "Do Not Disturb"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }
                                Text { text: ShellState.dnd ? "New notifications are hidden." : "Show incoming desktop notifications."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }
                            }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 53; height: 30; radius: 15; color: ShellState.dnd ? root.theme.accent : "#586577"
                                Rectangle { width: 22; height: 22; radius: 11; y: 4; x: ShellState.dnd ? parent.width - width - 4 : 4; color: "#f5f7fb" }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.dnd = !ShellState.dnd }
                            }
                        }
                    }

                    Text { anchors.top: dndCard.bottom; anchors.left: parent.left; anchors.topMargin: 22; text: "Default recording audio"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }
                    Text { anchors.top: dndCard.bottom; anchors.left: parent.left; anchors.topMargin: 44; text: "Choose what the screen recorder captures when it starts."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 10 }

                    Row {
                        id: recordModeRow
                        anchors.top: dndCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 69
                        spacing: 8
                        Repeater {
                            model: [
                                { key: "mute", title: "No audio", icon: "volume_off" },
                                { key: "sound", title: "System sound", icon: "speaker" },
                                { key: "mic", title: "Microphone", icon: "mic" },
                                { key: "both", title: "System + mic", icon: "graphic_eq" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: (recordModeRow.width - recordModeRow.spacing * 3) / 4
                                height: 83
                                radius: 14
                                color: ShellState.recordAudioMode === modelData.key ? "#293f5a" : "#192a3e"
                                border.width: ShellState.recordAudioMode === modelData.key ? 1 : 0
                                border.color: root.theme.panelBorder
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.icon; iconSize: 19; color: ShellState.recordAudioMode === modelData.key ? root.theme.accent : root.theme.textDim }
                                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.title; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 9; font.weight: 500 }
                                }
                                MouseArea { anchors.fill: parent; enabled: !ShellState.recordingActive; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setRecordAudioMode(modelData.key) }
                            }
                        }
                    }

                    Rectangle {
                        id: shellRestartCard
                        anchors.top: recordModeRow.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 23
                        height: 84
                        radius: 15
                        color: "#1b2d43"
                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 15
                            spacing: 12
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: "restart_alt"; iconSize: 20; color: root.theme.textDim }
                            Column {
                                width: parent.width - 180
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 4
                                Text { text: "Restart Quickshell"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 12; font.weight: 600 }
                                Text { text: "Reload the MikasaUI desktop shell."; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9 }
                            }
                            Item { width: 1; height: 1 }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 105; height: 35; radius: 11; color: restartShellMouse.containsMouse ? root.theme.accent : root.theme.toggleActive
                                Text { anchors.centerIn: parent; text: "Restart shell"; color: "#ffffff"; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 600 }
                                MouseArea { id: restartShellMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-ref-restart"]) }
                            }
                        }
                    }

                    Rectangle {
                        anchors.top: shellRestartCard.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 10
                        height: 36
                        radius: 11
                        color: restoreDefaultsMouse.containsMouse ? "#332c3b" : "#252637"
                        Text { anchors.centerIn: parent; text: "Restore MikasaUI settings defaults"; color: "#f0c3d0"; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 500 }
                        MouseArea { id: restoreDefaultsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.resetSettings() }
                    }
                }

                // About
                Item {
                    anchors.fill: parent
                    visible: root.page === "about"

                    Rectangle {
                        id: aboutHero
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 150
                        radius: 18
                        color: "#1b2d43"
                        border.width: 1
                        border.color: root.theme.panelBorder
                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 21
                            anchors.rightMargin: 20
                            spacing: 17
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 68; height: 68; radius: 22; color: root.theme.toggleActive
                                Icon { anchors.fill: parent; name: "hexagon"; iconSize: 36; color: "#ffffff" }
                            }
                            Column {
                                width: parent.width - 205
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5
                                Text { text: "MikasaUI"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 23; font.weight: 600 }
                                Text { text: "A calm, blue-toned Hyprland desktop."; color: root.theme.textDim; font.family: root.theme.fontFamily; font.pixelSize: 11 }
                                Text { text: "Version " + ShellState.appVersion + " · Development build"; color: root.theme.accent; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 600 }
                            }
                            Item { width: 1; height: 1 }
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 122; height: 37; radius: 11; color: githubMouse.containsMouse ? "#2c4561" : "#22364f"
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 7
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "open_in_new"; iconSize: 15; color: root.theme.text }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: "GitHub"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 500 }
                                }
                                MouseArea { id: githubMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/nopvi/MikasaUI"]) }
                            }
                        }
                    }

                    Text { anchors.top: aboutHero.bottom; anchors.left: parent.left; anchors.topMargin: 20; text: "System information"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 13; font.weight: 600 }

                    Grid {
                        anchors.top: aboutHero.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 49
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        Repeater {
                            model: [
                                { title: "Hyprland", value: root.hyprlandVersion, icon: "window" },
                                { title: "Quickshell", value: root.quickshellVersion, icon: "widgets" },
                                { title: "Kernel", value: root.kernelVersion, icon: "memory" },
                                { title: "Shell config", value: "ref · Quickshell + Hyprland Lua", icon: "terminal" }
                            ]
                            Rectangle {
                                required property var modelData
                                width: (pageHost.width - 10) / 2
                                height: 76
                                radius: 13
                                color: "#192a3e"
                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 10
                                    spacing: 10
                                    Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; iconSize: 18; color: root.theme.accent }
                                    Column {
                                        width: parent.width - 42
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4
                                        Text { text: modelData.title; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9; font.weight: 600 }
                                        Text { width: parent.width; text: modelData.value || "Unavailable"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 10; font.weight: 500; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }
                    }

                    Row {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        spacing: 16
                        Text { text: "GPL-3.0"; color: root.theme.textMuted; font.family: root.theme.fontFamily; font.pixelSize: 9 }
                        Text {
                            text: "Credits and acknowledgements"
                            color: root.theme.accent
                            font.family: root.theme.fontFamily
                            font.pixelSize: 9
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", "https://github.com/nopvi/MikasaUI/blob/main/CREDITS.md"]) }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: wallpaperPicker

            anchors.fill: parent
            z: 20
            visible: root.wallpaperPickerOpen
            radius: 26
            color: "#0f1d30"

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: mouse => mouse.accepted = true
            }

            Column {
                anchors.fill: parent
                anchors.margins: 26
                spacing: 14

                Row {
                    width: parent.width
                    height: 46
                    spacing: 12

                    Rectangle {
                        width: 42
                        height: 42
                        radius: 13
                        color: root.theme.toggleActive
                        Icon { anchors.fill: parent; name: "wallpaper"; iconSize: 21; color: "#ffffff" }
                    }

                    Column {
                        width: parent.width - 158
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text { text: "Choose wallpaper"; color: root.theme.text; font.family: root.theme.fontFamily; font.pixelSize: 19; font.weight: 600 }
                        Text {
                            width: parent.width
                            text: root.wallpaperFolder.toString().replace(/^file:\/\//, "")
                            color: root.theme.textMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                        }
                    }

                    Rectangle {
                        width: 42
                        height: 38
                        radius: 11
                        color: wallpaperUpMouse.containsMouse && wallpaperFolderModel.parentFolder.toString() !== root.wallpaperFolder.toString() ? "#334863" : "#1b2d43"
                        opacity: wallpaperFolderModel.parentFolder.toString() !== root.wallpaperFolder.toString() ? 1 : 0.4
                        Icon { anchors.fill: parent; name: "arrow_upward"; iconSize: 18; color: root.theme.textDim }
                        MouseArea {
                            id: wallpaperUpMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const parentUrl = wallpaperFolderModel.parentFolder.toString();
                                if (parentUrl.length > 0 && parentUrl !== root.wallpaperFolder.toString())
                                    root.wallpaperFolder = wallpaperFolderModel.parentFolder;
                            }
                        }
                    }

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 12
                        color: wallpaperCloseMouse.containsMouse ? "#334863" : "#1b2d43"
                        Icon { anchors.fill: parent; name: "close"; iconSize: 18; color: root.theme.textDim }
                        MouseArea { id: wallpaperCloseMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.wallpaperPickerOpen = false }
                    }
                }

                Item {
                    width: parent.width
                    height: 34

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Repeater {
                            model: root.wallpaperLocations

                            Rectangle {
                                required property var modelData
                                width: locationText.implicitWidth + 26
                                height: 32
                                radius: 10
                                color: root.wallpaperFolder.toString() === modelData.url ? root.theme.toggleActive : locationMouse.containsMouse ? "#243a55" : "#172a40"
                                border.width: 1
                                border.color: root.theme.panelBorder

                                Text {
                                    id: locationText
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: root.theme.text
                                    font.family: root.theme.fontFamily
                                    font.pixelSize: 10
                                    font.weight: 500
                                }
                                MouseArea {
                                    id: locationMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.wallpaperFolder = modelData.url
                                }
                            }
                        }
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Open a folder, or click an image to apply it"
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    width: parent.width
                    height: parent.height - 122
                    radius: 16
                    color: "#122237"
                    border.width: 1
                    border.color: root.theme.panelBorder
                    clip: true

                    GridView {
                        id: wallpaperGrid

                        anchors.fill: parent
                        anchors.margins: 12
                        clip: true
                        cellWidth: 174
                        cellHeight: 148
                        boundsBehavior: Flickable.StopAtBounds
                        model: wallpaperFolderModel
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            width: wallpaperGrid.cellWidth - 12
                            height: wallpaperGrid.cellHeight - 12
                            radius: 12
                            color: wallpaperTileMouse.containsMouse ? "#223a56" : "#172a40"
                            border.width: !fileIsDir && root.wallpaperUrl(fileUrl.toString()) === root.wallpaperUrl(ShellState.wallpaperPath) ? 2 : 1
                            border.color: !fileIsDir && root.wallpaperUrl(fileUrl.toString()) === root.wallpaperUrl(ShellState.wallpaperPath) ? root.theme.accent : root.theme.panelBorder

                            Image {
                                anchors.fill: parent
                                anchors.margins: 5
                                anchors.bottomMargin: 27
                                visible: !fileIsDir
                                source: fileIsDir ? "" : fileUrl
                                sourceSize.width: 320
                                sourceSize.height: 220
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                clip: true
                            }

                            Icon {
                                visible: fileIsDir
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: -12
                                name: "folder"
                                iconSize: 40
                                color: root.theme.accent
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                anchors.bottomMargin: 8
                                text: fileName
                                color: root.theme.text
                                font.family: root.theme.fontFamily
                                font.pixelSize: 10
                                font.weight: 500
                                elide: Text.ElideMiddle
                            }

                            MouseArea {
                                id: wallpaperTileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (fileIsDir)
                                        root.wallpaperFolder = fileUrl;
                                    else
                                        root.applyWallpaper(fileUrl);
                                }
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: wallpaperFolderModel.count === 0
                        text: "No folders or images here"
                        color: root.theme.textMuted
                        font.family: root.theme.fontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    FolderListModel {
        id: wallpaperFolderModel

        folder: root.wallpaperFolder
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp"]
        caseSensitive: false
        sortField: FolderListModel.Name
        sortCaseSensitive: false
        showDirs: true
        showFiles: true
        showDirsFirst: true
        showHidden: false
        showDotAndDotDot: false
    }

    Process {
        id: picturesDirReader

        command: ["xdg-user-dir", "PICTURES"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const dir = text.trim();
                if (dir.length > 0 && dir.charAt(0) === "/")
                    root.picturesDir = dir;
            }
        }
    }

    Timer {
        id: volumeDebounce
        interval: 90
        onTriggered: Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", Math.round(ShellState.volume * 100) + "%"])
    }

    Timer {
        id: brightnessDebounce
        interval: 100
        onTriggered: Quickshell.execDetached(["brightnessctl", "set", Math.round(ShellState.brightness * 100) + "%"])
    }

    Process {
        id: audioReader
        command: ["sh", "-c", "pactl get-default-sink; pactl --format=json list sinks"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const split = text.indexOf("\n");
                if (split < 0)
                    return;
                root.defaultAudioOutput = text.slice(0, split).trim();
                try {
                    root.audioOutputs = JSON.parse(text.slice(split + 1));
                } catch (e) {
                    root.audioOutputs = [];
                }
            }
        }
    }

    Process {
        id: powerProfileReader
        command: ["powerprofilesctl", "get"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const value = text.trim();
                if (value.length > 0)
                    root.powerProfile = value;
            }
        }
    }

    Process {
        id: aboutReader
        command: ["sh", "-c", "hyprctl version -j 2>/dev/null | jq -r '.version // \"Unavailable\"'; \"$HOME/.local/bin/qs\" --version 2>/dev/null | head -n 1 || printf 'Unavailable\\n'; uname -r"]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                root.hyprlandVersion = lines[0] || "Unavailable";
                root.quickshellVersion = lines[1] || "Unavailable";
                root.kernelVersion = lines[2] || "Unavailable";
            }
        }
    }

    Connections {
        target: root.pendingNetwork
        function onConnectionFailed(reason): void {
            root.wifiError = String(reason || "Connection failed");
            root.pendingNetwork = null;
        }
    }

    IpcHandler {
        target: "settings"
        function toggle(): void { ShellState.settingsOpen = !ShellState.settingsOpen; }
        function open(): void { ShellState.settingsOpen = true; }
        function close(): void { ShellState.settingsOpen = false; }
        function page(name: string): void {
            const valid = ["network", "bluetooth", "personalization", "sound", "power", "shell", "about"];
            if (valid.indexOf(name) >= 0) {
                root.page = name;
                ShellState.settingsOpen = true;
            }
        }
    }
}
