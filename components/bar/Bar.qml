import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."
import "sub"

PanelWindow {
    id: barWindow

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.exclusiveZone: 50

    anchors {
        top: true
        left: true
        right: true
    }

    height: 55
    color: "transparent"

    Rectangle {
        id: barBackground
        anchors {
            top: parent.top
            topMargin: 8
            horizontalCenter: parent.horizontalCenter
        }
        width: Math.min(parent.width - 40, 1800)
        height: 44
        radius: 15
        color: Theme.bgMain
        border.width: 1
        border.color: Theme.bgAlt

        Item {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            // --- IZQUIERDA: Power + Reloj + [Bluetooth | WiFi] ---
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                MenuWidget {}
                ClockWidget {}
                ConnectionsWidget {}
            }

            // --- CENTRO: Workspaces dinámicos de Niri ---
            Row {
                anchors.centerIn: parent
                WorkspacesWidget {}
            }

            // --- DERECHA: Ventana Activa + [Vol | Bri | Bat] + [Idioma | SwayNC] ---
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                // Píldora de Ventana Activa (se oculta sola si el escritorio está vacío)
                Rectangle {
                    visible: ShellState.activeWindowTitle !== ""
                    implicitWidth: winText.implicitWidth + 24
                    implicitHeight: 30
                    radius: 15
                    color: Theme.bgAlt

                    Text {
                        id: winText
                        anchors.centerIn: parent
                        text: ShellState.activeWindowTitle
                        color: Theme.yellow
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.bold: true
                    }
                }

                // Píldora Triple: Audio + Brillo + Batería
                SystemPillWidget {}

                // Píldora: Idioma + Notificaciones (SwayNC)
                Rectangle {
                    implicitWidth: rightPill.implicitWidth + 24
                    implicitHeight: 30
                    radius: 15
                    color: Theme.bgAlt

                    Row {
                        id: rightPill
                        anchors.centerIn: parent
                        spacing: 8

                        Text { // Idioma del teclado
                            anchors.verticalCenter: parent.verticalCenter
                            text: ShellState.kbLayout
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.bold: true
                        }

                        Text { // divisor
                            anchors.verticalCenter: parent.verticalCenter
                            text: ""
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 13
                        }

                        Item { // Icono de notificaciones
                            implicitWidth: 20
                            implicitHeight: 30

                            Text {
                                anchors.centerIn: parent
                                text: ""
                                color: Theme.red
                                font.family: Theme.font
                                font.pixelSize: 14
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.LeftButton)
                                        Quickshell.execDetached(["swaync-client", "-t", "-sw"])
                                    else
                                        Quickshell.execDetached(["swaync-client", "-d", "-sw"])
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}