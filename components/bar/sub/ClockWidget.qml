import QtQuick
import "../../.."

Rectangle {
    implicitWidth: clockLabel.implicitWidth + 24
    implicitHeight: 30
    radius: 15
    color: ShellState.activePopup === "calendar" ? Theme.bgHover : Theme.bgAlt

    property string timeStr: ""

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: parent.timeStr = Qt.formatDateTime(new Date(), "hh:mm AP")
    }

    Text {
        id: clockLabel
        anchors.centerIn: parent
        text: parent.timeStr
        color: Theme.white
        font.family: Theme.font
        font.pixelSize: 13
        font.bold: true
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ShellState.togglePopup("calendar")
    }
}