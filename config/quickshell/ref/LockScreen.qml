import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: root

    property string passwordText: ""
    property bool authenticating: false
    property bool failed: false

    function tryUnlock(): void {
        if (!passwordText || authenticating)
            return;
        failed = false;
        authenticating = true;
        pam.start();
    }

    PamContext {
        id: pam
        configDirectory: Quickshell.env("HOME") + "/.config/quickshell/ref/pam"
        config: "qs-lock"

        onPamMessage: {
            if (responseRequired)
                respond(root.passwordText);
        }

        onCompleted: result => {
            root.authenticating = false;
            if (result === PamResult.Success) {
                root.passwordText = "";
                ShellState.locked = false;
            } else {
                root.passwordText = "";
                root.failed = true;
            }
        }

        onError: {
            root.authenticating = false;
            root.passwordText = "";
            root.failed = true;
        }
    }

    WlSessionLock {
        id: sessionLock
        locked: ShellState.locked

        WlSessionLockSurface {
            id: lockSurface
            color: "#101b2c"

            Image {
                anchors.fill: parent
                source: Qt.resolvedUrl("assets/wallpaper.png")
                fillMode: Image.PreserveAspectCrop
                opacity: 0.32
            }

            Rectangle {
                anchors.fill: parent
                color: "#c9101b2c"
            }

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - 48, 440)
                spacing: 16

                Text {
                    id: lockClock
                    anchors.horizontalCenter: parent.horizontalCenter
                    property date now: new Date()
                    text: `${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`
                    color: "#f0f4fb"
                    font.family: "Rubik"
                    font.pixelSize: 64
                    font.weight: 500

                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: lockClock.now = new Date()
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Enter your password to unlock"
                    color: "#cad6e6"
                    font.family: "Rubik"
                    font.pixelSize: 15
                }

                TextField {
                    id: passwordField
                    width: parent.width
                    focus: ShellState.locked && !root.authenticating
                    enabled: !root.authenticating
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData
                    placeholderText: "Password"
                    color: "#f0f4fb"
                    placeholderTextColor: "#98a9bf"
                    font.family: "Rubik"
                    font.pixelSize: 16
                    onTextChanged: root.passwordText = text
                    onAccepted: root.tryUnlock()
                    background: Rectangle {
                        radius: 12
                        color: "#db17283f"
                        border.width: 1
                        border.color: "#6c8db2"
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.failed
                    text: "Incorrect password. Try again."
                    color: "#ff9b9b"
                    font.family: "Rubik"
                    font.pixelSize: 14
                }

                Button {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.authenticating ? "Checking…" : "Unlock"
                    enabled: !root.authenticating && root.passwordText.length > 0
                    onClicked: root.tryUnlock()
                }
            }
        }
    }
}
