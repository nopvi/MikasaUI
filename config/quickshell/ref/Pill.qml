import QtQuick

Rectangle {
    id: root

    property bool interactive: false
    property int pillHeight: 36
    property int hPadding: 13
    property int spacing: 8
    property color bg: "#d1133b68"
    signal clicked(var mouse)
    signal wheel(var event)

    implicitHeight: pillHeight
    implicitWidth: row.implicitWidth + hPadding * 2
    height: pillHeight
    radius: height / 2
    color: bg

    default property alias contentData: row.data

    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.spacing
    }

    MouseArea {
        id: interaction
        anchors.fill: parent
        enabled: root.interactive
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: event => root.wheel(event)
    }
}
