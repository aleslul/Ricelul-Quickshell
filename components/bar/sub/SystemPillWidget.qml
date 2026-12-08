import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../../.."

Rectangle {
    id: pillRoot
    implicitWidth: pillRow.implicitWidth + 28
    implicitHeight: 30
    radius: 15
    color: Theme.bgAlt

    property int volume: 0
    property int brightness: 100

    readonly property var battDevice: UPower.displayDevice
    readonly property int capacity: battDevice ? Math.round(battDevice.percentage * 100) : 100
    readonly property bool isCharging: !UPower.onBattery

    function refreshVolume() {
        if (!volProc.running) {
            volProc.running = true
        }
    }

    function refreshBrightness() {
        if (!briProc.running) {
            briProc.running = true
        }
    }

    Process {
        id: volProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var line = data.trim()
                if (line.indexOf("[MUTED]") !== -1) {
                    pillRoot.volume = 0
                    return
                }
                var parts = line.split(/\s+/)
                if (parts.length >= 2) {
                    var val = parseFloat(parts[1])
                    if (!isNaN(val)) {
                        pillRoot.volume = Math.round(val * 100)
                    }
                }
            }
        }
    }

    Process {
        id: briProc
        command: ["brightnessctl", "-m"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var fields = data.trim().split(",")
                if (fields.length >= 4) {
                    var pct = parseInt(fields[3].replace("%", ""), 10)
                    if (!isNaN(pct)) {
                        pillRoot.brightness = pct
                    }
                }
            }
        }
    }

    Timer {
        id: syncDebounce
        interval: 120
        repeat: false
        property bool needVol: false
        property bool needBri: false
        onTriggered: {
            if (needVol) {
                needVol = false
                pillRoot.refreshVolume()
            }
            if (needBri) {
                needBri = false
                pillRoot.refreshBrightness()
            }
        }
    }

    Timer {
        interval: 2500
        running: true
        repeat: true
        onTriggered: {
            pillRoot.refreshVolume()
            pillRoot.refreshBrightness()
        }
    }

    Row {
        id: pillRow
        anchors.centerIn: parent
        spacing: 14

        // 1. VOLUMEN (Abre MusicCenter)
        Item {
            implicitWidth: volRow.implicitWidth
            implicitHeight: 30

            Row {
                id: volRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: pillRoot.volume === 0 ? "" : (pillRoot.volume < 50 ? "" : "")
                    color: Theme.blue
                    font.family: Theme.font
                    font.pixelSize: 14
                }
                Text {
                    text: pillRoot.volume + "%"
                    color: Theme.white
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
                        ShellState.togglePopup("music")
                    } else {
                        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                        syncDebounce.needVol = true
                        syncDebounce.restart()
                    }
                }
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0)
                        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "0.02+", "-l", "1.0"])
                    else
                        Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "0.02-"])
                    syncDebounce.needVol = true
                    syncDebounce.restart()
                }
            }
        }

        // 2. BRILLO (Abre ActionCenter)
        Item {
            implicitWidth: briRow.implicitWidth
            implicitHeight: 30

            Row {
                id: briRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: "󰌵"
                    color: Theme.yellow
                    font.family: Theme.font
                    font.pixelSize: 14
                }
                Text {
                    text: pillRoot.brightness + "%"
                    color: Theme.white
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.bold: true
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.togglePopup("actioncenter")
                onWheel: wheel => {
                    if (wheel.angleDelta.y > 0)
                        Quickshell.execDetached(["brightnessctl", "set", "+5%"])
                    else
                        Quickshell.execDetached(["brightnessctl", "set", "5%-"])
                    syncDebounce.needBri = true
                    syncDebounce.restart()
                }
            }
        }

        // 3. BATERÍA
        Row {
            spacing: 6
            anchors.verticalCenter: parent.verticalCenter

            Text {
                text: isCharging ? "" : (capacity > 20 ? "" : "")
                color: capacity <= 20 && !isCharging ? Theme.red : Theme.green
                font.family: Theme.font
                font.pixelSize: 13
            }
            Text {
                text: capacity + "%"
                color: Theme.white
                font.family: Theme.font
                font.pixelSize: 13
                font.bold: true
            }
        }
    }
}