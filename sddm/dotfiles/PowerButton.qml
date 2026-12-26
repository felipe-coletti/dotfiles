// Ícone clicável do canto inferior direito (reiniciar / desligar)
import QtQuick 2.15

Text {
    id: button

    property string icon
    // A cor vem do Main.qml, que conhece o tema
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    text: icon
    font.family: "JetBrainsMono Nerd Font"
    font.pixelSize: 22

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}