import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var theme

    property real motionProgress: ShellState.recordingActive ? 1 : 0
    readonly property string audioLabel: ShellState.recordingAudioLabel(ShellState.recordingAudio)
    readonly property string elapsedText: {
        const total = Math.max(0, ShellState.recordingElapsed);
        const minutes = Math.floor(total / 60);
        const seconds = total % 60;
        return (minutes < 10 ? "0" : "") + minutes + ":" + (seconds < 10 ? "0" : "") + seconds;
    }

    screen: Quickshell.screens[0]
    anchors.bottom: true
    anchors.left: true
    margins.bottom: 24
    margins.left: Math.round((screen.width - implicitWidth) / 2)
    implicitWidth: 356
    implicitHeight: 58
    visible: root.motionProgress > 0
    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "ref-recording"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    Behavior on motionProgress {
        NumberAnimation {
            duration: ShellState.recordingActive ? 360 : 240
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1]
        }
    }

    Rectangle {
        width: parent.width
        height: parent.height
        y: (1 - root.motionProgress) * 16
        opacity: root.motionProgress
        scale: 0.96 + 0.04 * root.motionProgress
        transformOrigin: Item.Bottom
        radius: 19
        color: root.theme.panelBg
        border.width: 1
        border.color: root.theme.panelBorder

        Item {
            id: indicator

            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 28
            height: 28

            Rectangle {
                id: pulse

                anchors.centerIn: parent
                width: 24
                height: 24
                radius: 12
                color: ShellState.recordingPaused ? "#e1ae58" : "#e05265"
                opacity: 0.24

                SequentialAnimation on opacity {
                    running: root.visible && !ShellState.recordingPaused
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.34; to: 0.08; duration: 900; easing.type: Easing.InOutQuad }
                    NumberAnimation { from: 0.08; to: 0.34; duration: 900; easing.type: Easing.InOutQuad }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                color: ShellState.recordingPaused ? "#f0c36b" : "#ee6272"
            }
        }

        Column {
            anchors.left: indicator.right
            anchors.leftMargin: 10
            anchors.right: pauseButton.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: ShellState.recordingPaused ? "Recording paused" : "Recording"
                color: root.theme.text
                font.family: root.theme.fontFamily
                font.pixelSize: 14
                font.weight: 600
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: (ShellState.recordingPaused ? "Paused" : root.elapsedText) + " · " + root.audioLabel
                color: root.theme.textDim
                font.family: root.theme.fontFamily
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Rectangle {
            id: pauseButton

            anchors.right: stopButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: 19
            color: pauseMouse.containsMouse ? "#5576a3" : "#385374"
            border.width: 1
            border.color: "#55a9c4e8"

            Icon {
                anchors.centerIn: parent
                name: ShellState.recordingPaused ? "play_arrow" : "pause"
                iconSize: 21
                color: "#f4f8fd"
            }

            MouseArea {
                id: pauseMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleRecordingPause()
            }
        }

        Rectangle {
            id: stopButton

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: 19
            color: stopMouse.containsMouse ? "#c95566" : "#a73f51"
            border.width: 1
            border.color: "#66f0a0b0"

            Icon {
                anchors.centerIn: parent
                name: "stop"
                iconSize: 18
                color: "#ffffff"
            }

            MouseArea {
                id: stopMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.stopRecording()
            }
        }
    }
}
