import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell

Item {
    id: root

    property var theme
    property bool locked: true
    property string passwordText: ""
    property bool authenticating: false
    property bool failed: false
    property bool showPassword: false
    property date now: new Date()

    signal unlockRequested()
    signal passwordChanged(string text)

    readonly property string timeText: String(now.getHours()).padStart(2, "0") + ":" + String(now.getMinutes()).padStart(2, "0")
    readonly property string dateText: {
        const weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        const d = now;
        return weekdays[d.getDay()] + ", " + d.getDate() + " " + months[d.getMonth()] + " " + d.getFullYear();
    }
    readonly property string userName: {
        const user = Quickshell.env("USER") || "User";
        return user.charAt(0).toUpperCase() + user.slice(1);
    }

    clip: true

    onPasswordTextChanged: {
        if (passwordText.length === 0)
            showPassword = false;
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // Softened wallpaper backdrop
    Image {
        anchors.fill: parent
        anchors.margins: -24
        source: Qt.resolvedUrl("assets/wallpaper.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: true
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 0.75
            blurMax: 80
            saturation: 0.85
            brightness: -0.06
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a6163c68" }
            GradientStop { position: 0.48; color: "#8c102b49" }
            GradientStop { position: 1.0; color: "#d60c1b2f" }
        }
    }

    // Clicking empty space returns focus to the password field.
    MouseArea {
        anchors.fill: parent
        onClicked: {
            if (root.locked && !root.authenticating)
                passwordField.forceActiveFocus();
        }
    }

    // Top bar in the same capsule style as the desktop bar
    Rectangle {
        id: brandPill

        anchors.left: parent.left
        anchors.leftMargin: 26
        anchors.top: parent.top
        anchors.topMargin: 24
        width: brandRow.implicitWidth + 30
        height: 40
        radius: height / 2
        color: root.theme.barPill
        border.width: 1
        border.color: "#22a9c4e8"

        Row {
            id: brandRow

            anchors.centerIn: parent
            height: 22
            spacing: 9

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                source: Qt.resolvedUrl("assets/hyprland.svg")
                fillMode: Image.PreserveAspectFit
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "MikasaUI"
                color: root.theme.text
                font.family: root.theme.fontFamily
                font.pixelSize: 14
                font.weight: 600
                font.letterSpacing: 0.3
            }
        }
    }

    Rectangle {
        id: lockStatusPill

        anchors.right: parent.right
        anchors.rightMargin: 26
        anchors.top: parent.top
        anchors.topMargin: 24
        width: statusRow.implicitWidth + 28
        height: 40
        radius: height / 2
        color: root.theme.barPill
        border.width: 1
        border.color: "#22a9c4e8"

        Row {
            id: statusRow

            anchors.centerIn: parent
            height: 20
            spacing: 7

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                iconSize: 16
                color: root.theme.text
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Locked"
                color: root.theme.text
                font.family: root.theme.fontFamily
                font.pixelSize: 13
                font.weight: 500
            }
        }
    }

    Column {
        id: centerColumn

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -10
        width: Math.min(parent.width - 48, 460)
        spacing: 0

        Text {
            id: clockText

            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeText
            color: root.theme.text
            font.family: root.theme.fontFamily
            font.pixelSize: Math.max(76, Math.min(124, root.height * 0.112))
            font.weight: 500
            font.letterSpacing: -2
        }

        Item { width: 1; height: 8 }

        Rectangle {
            id: datePill

            anchors.horizontalCenter: parent.horizontalCenter
            width: dateRow.implicitWidth + 32
            height: 36
            radius: height / 2
            color: root.theme.barPill
            border.width: 1
            border.color: "#1fa9c4e8"

            Row {
                id: dateRow

                anchors.centerIn: parent
                height: 20
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "calendar_month"
                    iconSize: 17
                    color: root.theme.textDim
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.dateText
                    color: root.theme.text
                    font.family: root.theme.fontFamily
                    font.pixelSize: 14
                    font.weight: 500
                    font.letterSpacing: 0.2
                }
            }
        }

        Item { width: 1; height: 34 }

        Rectangle {
            id: loginCard

            width: parent.width
            height: cardColumn.implicitHeight + 48
            radius: 26
            color: root.theme.panelBg
            border.width: 1
            border.color: root.theme.panelBorder

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#16ffffff" }
                    GradientStop { position: 0.42; color: "#00ffffff" }
                }
            }

            Column {
                id: cardColumn

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 26
                anchors.rightMargin: 26
                anchors.topMargin: 24
                spacing: 16

                Row {
                    id: headerRow

                    width: parent.width
                    height: 54
                    spacing: 14

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 54
                        height: 54
                        radius: 27
                        border.width: 1
                        border.color: "#55a9c4e8"
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "#6389bd" }
                            GradientStop { position: 1.0; color: "#345680" }
                        }

                        Icon {
                            anchors.centerIn: parent
                            name: "person"
                            iconSize: 28
                            color: root.theme.text
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 68
                        spacing: 2

                        Text {
                            text: "Welcome back"
                            color: root.theme.textMuted
                            font.family: root.theme.fontFamily
                            font.pixelSize: 12
                            font.weight: 400
                            font.letterSpacing: 0.3
                        }

                        Text {
                            width: parent.width
                            text: root.userName
                            color: root.theme.text
                            font.family: root.theme.fontFamily
                            font.pixelSize: 19
                            font.weight: 600
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    id: passwordBox

                    width: parent.width
                    height: 54
                    radius: 16
                    color: "#1b3555"
                    border.width: 1
                    border.color: root.failed ? "#c95a6c"
                        : passwordField.activeFocus ? "#9ebce8" : "#476b96"
                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: "transparent"
                        border.width: 2
                        border.color: "#55a9c4e8"
                        opacity: passwordField.activeFocus && !root.failed ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }

                    Icon {
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        name: "lock"
                        iconSize: 20
                        color: passwordField.activeFocus ? root.theme.text : root.theme.textMuted
                    }

                    TextField {
                        id: passwordField

                        anchors.fill: parent
                        anchors.leftMargin: 48
                        anchors.rightMargin: 46
                        padding: 0
                        verticalAlignment: TextInput.AlignVCenter
                        focus: root.locked && !root.authenticating
                        enabled: root.locked && !root.authenticating
                        echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        placeholderText: "Enter your password"
                        placeholderTextColor: root.theme.textMuted
                        color: root.theme.text
                        selectionColor: "#5f79ab"
                        selectedTextColor: "#ffffff"
                        font.family: root.theme.fontFamily
                        font.pixelSize: 15
                        font.weight: 400
                        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        selectByMouse: true
                        text: root.passwordText
                        onTextChanged: {
                            if (text !== root.passwordText)
                                root.passwordChanged(text);
                        }
                        onAccepted: root.unlockRequested()
                        background: Item {}
                    }

                    Item {
                        id: visibilityButton

                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 46
                        opacity: root.authenticating ? 0.45 : 1

                        Icon {
                            anchors.centerIn: parent
                            name: root.showPassword ? "visibility_off" : "visibility"
                            iconSize: 20
                            color: visibilityArea.containsMouse ? root.theme.text : root.theme.textMuted
                        }

                        MouseArea {
                            id: visibilityArea

                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !root.authenticating
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showPassword = !root.showPassword
                        }
                    }
                }

                Rectangle {
                    id: errorBanner

                    visible: root.failed
                    width: parent.width
                    height: 38
                    radius: 12
                    color: "#38c7475c"
                    border.width: 1
                    border.color: "#77e497a0"

                    Row {
                        anchors.centerIn: parent
                        height: 20
                        spacing: 7

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "error"
                            iconSize: 17
                            color: "#ffd6d6"
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Incorrect password. Try again."
                            color: "#ffe1e1"
                            font.family: root.theme.fontFamily
                            font.pixelSize: 12
                            font.weight: 500
                        }
                    }
                }

                Rectangle {
                    id: unlockButton

                    readonly property bool ready: !root.authenticating && root.passwordText.length > 0
                    readonly property bool hovered: unlockArea.containsMouse

                    width: parent.width
                    height: 52
                    radius: 16
                    color: root.authenticating ? "#4b668f"
                        : ready ? (hovered ? "#6f8dc2" : "#5f79ab") : "#2d4667"
                    border.width: 1
                    border.color: ready || root.authenticating ? "#33ffffff" : "#1aa9c4e8"
                    opacity: ready || root.authenticating ? 1 : 0.72
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on opacity { NumberAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        height: 22
                        spacing: 9

                        Item {
                            id: actionIconWrap

                            anchors.verticalCenter: parent.verticalCenter
                            width: 19
                            height: 19

                            Icon {
                                anchors.centerIn: parent
                                name: root.authenticating ? "progress_activity" : "lock_open"
                                iconSize: 18
                                color: "#f8fbff"
                            }

                            RotationAnimation on rotation {
                                running: root.authenticating
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 900
                                direction: RotationAnimation.Clockwise
                                onRunningChanged: if (!running) actionIconWrap.rotation = 0
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.authenticating ? "Checking…" : "Unlock"
                            color: "#f8fbff"
                            font.family: root.theme.fontFamily
                            font.pixelSize: 14
                            font.weight: 600
                        }
                    }

                    MouseArea {
                        id: unlockArea

                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: unlockButton.ready
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.unlockRequested()
                    }
                }

                Text {
                    width: parent.width
                    text: "Press Enter to unlock"
                    horizontalAlignment: Text.AlignHCenter
                    color: root.theme.textMuted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 11
                    font.weight: 400
                }
            }
        }
    }
}
