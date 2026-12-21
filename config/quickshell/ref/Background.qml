import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    screen: Quickshell.screens[0]
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "black"
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "ref-background"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    Image {
        anchors.fill: parent
        source: ShellState.wallpaperPath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: true
    }
}
