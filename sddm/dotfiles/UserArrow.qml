// Seta ao lado do nome do usuário, para trocar de usuário
import QtQuick 2.15

Text {
    id: arrow

    property string icon
    // A cor vem do Main.qml, que conhece o tema
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    text: icon
    font.family: "JetBrainsMono Nerd Font"
    font.pointSize: 18

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: arrow.clicked()
    }
}
