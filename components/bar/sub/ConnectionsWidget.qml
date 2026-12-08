import QtQuick
import Quickshell
import Quickshell.Io
import "../../.."

Rectangle {
    id: connRoot
    implicitWidth: connRow.implicitWidth + 28
    implicitHeight: 30
    radius: 15
    color: Theme.bgAlt

    property string ssid: ""
    property bool btOn: false

    Process {
        id: netProc
        command: ["sh", "-c", "nmcli -t -f NAME,TYPE connection show --active | grep -E ':(wifi|802-11-wireless)$' | head -n1 | cut -d: -f1"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                connRoot.ssid = data.trim()
            }
        }
    }

    Process {
        id: btProc
        command: ["sh", "-c", "bluetoothctl show | grep -q 'Powered: yes' && echo 1 || echo 0"]
        running: true
        stdout: SplitParser {
            onRead: data => connRoot.btOn = (data.trim() === "1")
        }
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        onTriggered: {
            netProc.running = true
            btProc.running = true
        }
    }

    Row {
        id: connRow
        anchors.centerIn: parent
        spacing: 12

        // Bluetooth
        Item {
            implicitWidth: btText.implicitWidth
            implicitHeight: 30

            Text {
                id: btText
                anchors.centerIn: parent
                text: btOn ? "" : "󰂲"
                color: Theme.blue
                font.family: Theme.font
                font.pixelSize: 15
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["blueman-manager"])
            }
        }

        // WiFi
        Item {
            implicitWidth: wifiRow.implicitWidth
            implicitHeight: 30

            Row {
                id: wifiRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: ssid !== "" ? "󰤨" : "󰌙"
                    color: ssid !== "" ? Theme.green : Theme.red
                    font.family: Theme.font
                    font.pixelSize: 14
                }

                Text {
                    text: ssid !== "" ? ssid : "Offline"
                    color: Theme.yellow
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.bold: true
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        ShellState.togglePopup("actioncenter")
                    } else {
                        Quickshell.execDetached(["cinnamon-settings", "network"])
                    }
                }
            }
        }
    }
}