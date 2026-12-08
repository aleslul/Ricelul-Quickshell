import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../.."

PanelWindow {
    id: musicWindow
    visible: ShellState.activePopup === "music"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-music"
    WlrLayershell.exclusiveZone: -1

    anchors {
        top: true
    }
    margins {
        top: 62
    }

    width: 430
    height: 135
    color: "transparent"

    property string title: "Sin reproducción"
    property string posStr: "0:00"
    property string lenStr: "0:00"
    property int pct: 0
    property bool isPlaying: false
    property string artUrl: ""

    Process {
        id: mprisProc
        command: ["sh", "-c", "
            echo 'TITLE:'$(playerctl metadata --format '{{ title }}' 2>/dev/null | cut -c1-28)
            echo 'STATUS:'$(playerctl status 2>/dev/null)
            echo 'POS:'$(playerctl metadata --format '{{ duration(position) }}' 2>/dev/null)
            echo 'LEN:'$(playerctl metadata --format '{{ duration(mpris:length) }}' 2>/dev/null)
            echo 'PCT:'$(playerctl metadata --format '{{ position / (mpris:length / 100) }}' 2>/dev/null | cut -d. -f1)
            echo 'ART:'$(playerctl metadata --format '{{ mpris:artUrl }}' 2>/dev/null)
        "]
        running: musicWindow.visible
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("TITLE:")) {
                    var t = line.substring(6).trim()
                    musicWindow.title = t !== "" ? t : "Offline"
                }
                else if (line.startsWith("STATUS:")) musicWindow.isPlaying = (line.substring(7).trim() === "Playing")
                else if (line.startsWith("POS:")) musicWindow.posStr = line.substring(4).trim() || "0:00"
                else if (line.startsWith("LEN:")) musicWindow.lenStr = line.substring(4).trim() || "0:00"
                else if (line.startsWith("PCT:")) musicWindow.pct = parseInt(line.substring(4).trim()) || 0
                else if (line.startsWith("ART:")) musicWindow.artUrl = line.substring(4).trim()
            }
        }
    }

    Timer {
        interval: 1000
        running: musicWindow.visible
        repeat: true
        onTriggered: mprisProc.running = true
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgMain
        radius: 16
        border.width: 2
        border.color: Theme.bgAlt

        Row {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12

            // Carátula del álbum
            Rectangle {
                width: 95
                height: 95
                radius: 12
                color: Theme.bgAlt
                anchors.verticalCenter: parent.verticalCenter
                clip: true

                Image {
                    anchors.fill: parent
                    source: musicWindow.artUrl
                    fillMode: Image.PreserveAspectCrop
                    visible: musicWindow.artUrl !== ""
                }

                Text {
                    anchors.centerIn: parent
                    text: ""
                    color: Theme.green
                    font.family: Theme.font
                    font.pixelSize: 38
                    visible: musicWindow.artUrl === ""
                }
            }

            // Controles de música
            Rectangle {
                width: parent.width - 107
                height: parent.height
                radius: 12
                color: Theme.bgAlt

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    spacing: 8

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: musicWindow.title
                        color: Theme.yellow
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.bold: true
                    }

                    // Barra de progreso
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8

                        Text { text: musicWindow.posStr; color: Theme.green; font.family: Theme.font; font.pixelSize: 10 }
                        Rectangle {
                            width: 155
                            height: 6
                            radius: 3
                            color: Theme.purple
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: parent.width * (Math.min(musicWindow.pct, 100) / 100)
                                height: parent.height
                                radius: 3
                                color: Theme.blue
                            }
                        }
                        Text { text: musicWindow.lenStr; color: Theme.green; font.family: Theme.font; font.pixelSize: 10 }
                    }

                    // Botones Anterior / Play / Siguiente
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 14

                        MusicBtn { icon: ""; cmd: ["playerctl", "loop", "Playlist"] }
                        MusicBtn { icon: "󰒮"; cmd: ["playerctl", "previous"] }

                        // Botón Play destacado en morado como en tu EWW
                        Rectangle {
                            width: 38
                            height: 32
                            radius: 10
                            color: playMa.containsMouse ? Theme.red : Theme.purpleLight

                            Text {
                                anchors.centerIn: parent
                                text: musicWindow.isPlaying ? "󰏤" : "󰐊"
                                color: Theme.white
                                font.family: Theme.font
                                font.pixelSize: 18
                            }

                            MouseArea {
                                id: playMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["playerctl", "play-pause"])
                                    mprisProc.running = true
                                }
                            }
                        }

                        MusicBtn { icon: "󰒭"; cmd: ["playerctl", "next"] }
                        MusicBtn { icon: ""; cmd: ["playerctl", "shuffle", "Toggle"] }
                    }
                }
            }
        }
    }

    component MusicBtn: Rectangle {
        property string icon: ""
        property var cmd: []
        width: 30
        height: 30
        radius: 8
        color: mma.containsMouse ? Theme.bgMain : "transparent"

        Text {
            anchors.centerIn: parent
            text: parent.icon
            color: Theme.white
            font.family: Theme.font
            font.pixelSize: 16
        }

        MouseArea {
            id: mma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Quickshell.execDetached(parent.cmd)
                mprisProc.running = true
            }
        }
    }
}