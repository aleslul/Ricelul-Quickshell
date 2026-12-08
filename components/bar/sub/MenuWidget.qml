import QtQuick
import "../../.."

Rectangle {
    implicitWidth: 34
    implicitHeight: 30
    radius: 15
    color: "transparent"

    Text {
        anchors.centerIn: parent
        text: "󰮫"
        color: mouseArea.containsMouse || ShellState.activePopup === "actioncenter" ? Theme.red : Theme.yellow
        font.family: Theme.font
        font.pixelSize: 20
        font.bold: true

        Behavior on color { ColorAnimation { duration: 150 } }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: ShellState.togglePopup("actioncenter")
    }
}