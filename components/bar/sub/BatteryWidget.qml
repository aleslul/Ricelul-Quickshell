import QtQuick
import Quickshell.Services.UPower
import ".."

Rectangle {
    implicitWidth: battContent.implicitWidth + 20
    implicitHeight: 30
    radius: 15
    color: Theme.bgAlt

    // Acceso directo al dispositivo de pantalla y estado de carga
    readonly property var device: UPower.displayDevice
    readonly property int capacity: device ? Math.round(device.percentage * 100) : 0
    readonly property bool isCharging: !UPower.onBattery

    Row {
        id: battContent
        anchors.centerIn: parent
        spacing: 8

        Text {
            text: isCharging ? "" : (capacity > 20 ? "" : "")
            color: capacity <= 20 && !isCharging ? Theme.red : Theme.green
            font.family: Theme.font
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: capacity + "%"
            color: Theme.white
            font.family: Theme.font
            font.pixelSize: 13
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}