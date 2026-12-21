import QtQuick

Text {
    id: root

    property string name: ""
    property int iconSize: 20
    property bool filled: true

    text: name
    color: "#ffffff"
    font.family: "Material Symbols Rounded"
    font.pixelSize: iconSize
    font.weight: 500
    font.hintingPreference: Font.PreferNoHinting
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    wrapMode: Text.NoWrap
    renderType: Text.QtRendering
}
