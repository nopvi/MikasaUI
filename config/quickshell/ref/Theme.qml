import QtQuick

QtObject {
    id: root

    // Fonts
    readonly property string fontFamily: "Rubik"
    readonly property string iconFont: "Material Symbols Rounded"

    // Palette sampled from the reference screenshot
    readonly property color text: "#eef4fc"
    readonly property color textDim: "#b6c4d8"
    readonly property color textMuted: "#8496ad"

    readonly property color barPill: "#d1133b68"
    readonly property color panelBg: "#e6112439"
    readonly property color panelBorder: "#26a9c4e8"

    readonly property color toggleActive: "#5f79ab"
    readonly property color toggleInactive: "#9c9a92"
    readonly property color toggleIcon: "#f2f6fd"

    readonly property color mediaCard: "#1a2b44"
    readonly property color mediaInner: "#122238"

    readonly property color sliderFill: "#5c7498"
    readonly property color sliderRest: "#989c9a"
    readonly property color sliderKnob: "#e6edf2"

    readonly property color switchTrack: "#c6ccd6"
    readonly property color switchKnobOff: "#0e1e33"

    readonly property color badge: "#c7475c"

    readonly property int barHeight: 48
    readonly property int sidebarWidth: 414
    readonly property int sidebarHeight: 846
    readonly property int sidebarTop: 40
    readonly property int sidebarRight: 10
}
