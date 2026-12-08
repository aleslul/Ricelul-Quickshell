import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../.."

PanelWindow {
    id: acWindow
    visible: ShellState.activePopup === "actioncenter"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-actioncenter"
    WlrLayershell.exclusiveZone: -1

    anchors {
        top: true
        left: true
    }
    margins {
        top: 62
        left: 20
    }

    width: 330
    height: 560
    color: "transparent"

    property string username: "aleslul"
    property string hostname: "arch"
    property string uptime: "0 mins"
    property string cpuUsage: "0%"
    property string ramUsage: "0G"
    property string diskUsage: "0G"
    property int volumeVal: 50
    property int brightVal: 100
    property bool wifiEnabled: true
    property bool btEnabled: true
    property bool nightEnabled: false
    property bool powerbankEnabled: false

    Process {
        id: powerbankStatusProc
        command: ["python3", "/home/aleslul/.config/quickshell/components/popups/powerbank_mode.py", "--status", "--json"]
        running: acWindow.visible
        stdout: SplitParser {
            onRead: line => {
                try {
                    var data = JSON.parse(line.trim())
                    acWindow.powerbankEnabled = Boolean(data.active)
                } catch (e) {}
            }
        }
    }

    Process {
        id: powerbankToggleProc
        command: ["python3", "/home/aleslul/.config/quickshell/components/popups/powerbank_mode.py", "--json"]
        running: false
        stdout: SplitParser {
            onRead: line => {
                try {
                    var data = JSON.parse(line.trim())
                    acWindow.powerbankEnabled = Boolean(data.active)
                } catch (e) {}
            }
        }
    }

    Process {
        id: sysInfoProc
        command: ["sh", "-c", "
            echo 'USER:'$(whoami)
            echo 'HOST:'$(cat /etc/hostname)
            echo 'UP:'$(uptime -p | cut -c3-)
            echo 'CPU:'$(awk '/^cpu / {usage=($2+$4)*100/($2+$4+$5)} END {printf \"%.0f%%\", usage}' /proc/stat)
            echo 'RAM:'$(free -h | awk '/^Mem:/ {print $3}')
            echo 'DISK:'$(df -h / | awk 'NR==2 {print $3}')
            echo 'VOL:'$(pamixer --get-volume 2>/dev/null || wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{print int($2*100)}')
            echo 'BRI:'$(brightnessctl -m | cut -d, -f4 | tr -d '%')
            rfkill list wifi | grep -q 'Soft blocked: no' && echo 'WIFI:1' || echo 'WIFI:0'
            bluetoothctl show | grep -q 'Powered: yes' && echo 'BT:1' || echo 'BT:0'
            pgrep -x hyprsunset >/dev/null && echo 'NIGHT:1' || echo 'NIGHT:0'
        "]
        running: acWindow.visible
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("USER:")) acWindow.username = line.substring(5).trim()
                else if (line.startsWith("HOST:")) acWindow.hostname = line.substring(5).trim()
                else if (line.startsWith("UP:")) acWindow.uptime = line.substring(3).trim()
                else if (line.startsWith("CPU:")) acWindow.cpuUsage = line.substring(4).trim()
                else if (line.startsWith("RAM:")) acWindow.ramUsage = line.substring(4).trim()
                else if (line.startsWith("DISK:")) acWindow.diskUsage = line.substring(5).trim()
                else if (line.startsWith("VOL:")) acWindow.volumeVal = parseInt(line.substring(4)) || 0
                else if (line.startsWith("BRI:")) acWindow.brightVal = parseInt(line.substring(4)) || 100
                else if (line.startsWith("WIFI:")) acWindow.wifiEnabled = (line.substring(5).trim() === "1")
                else if (line.startsWith("BT:")) acWindow.btEnabled = (line.substring(3).trim() === "1")
                else if (line.startsWith("NIGHT:")) acWindow.nightEnabled = (line.substring(6).trim() === "1")
            }
        }
    }

    Timer {
        interval: 2000
        running: acWindow.visible
        repeat: true
        onTriggered: sysInfoProc.running = true
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgMain
        radius: 18
        border.width: 2
        border.color: Theme.bgAlt

        Column {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            // 1. TOPCENTER: Perfil + CPU/RAM/DISK
            Row {
                spacing: 12
                width: parent.width

                Rectangle {
                    width: 80
                    height: 80
                    radius: 12
                    color: Theme.bgAlt
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: "file:///home/aleslul/Imágenes/aleslul.jpeg"
                        fillMode: Image.PreserveAspectCrop
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰣇"
                        color: Theme.blue
                        font.family: Theme.font
                        font.pixelSize: 36
                        visible: parent.children[0].status !== Image.Ready
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Text {
                        text: "󰣇 " + acWindow.username
                        color: Theme.white
                        font.family: Theme.font
                        font.pixelSize: 15
                        font.bold: true
                    }
                    Text {
                        text: acWindow.username + "@" + acWindow.hostname
                        color: Theme.red
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.bold: true
                    }
                    Text {
                        text: acWindow.uptime
                        color: Theme.blue
                        font.family: Theme.font
                        font.pixelSize: 11
                    }
                }
            }

            // Métricas CPU / RAM / DISK
            Rectangle {
                width: parent.width
                height: 64
                radius: 15
                color: Theme.bgAlt

                Row {
                    anchors.centerIn: parent
                    spacing: 36

                    Column {
                        spacing: 2
                        Text { text: ""; color: Theme.blue; font.family: Theme.font; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                        Text { text: acWindow.cpuUsage; color: Theme.blue; font.family: Theme.font; font.pixelSize: 13; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                    Column {
                        spacing: 2
                        Text { text: ""; color: Theme.green; font.family: Theme.font; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                        Text { text: acWindow.ramUsage; color: Theme.green; font.family: Theme.font; font.pixelSize: 13; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                    Column {
                        spacing: 2
                        Text { text: "󰋊"; color: Theme.red; font.family: Theme.font; font.pixelSize: 20; anchors.horizontalCenter: parent.horizontalCenter }
                        Text { text: acWindow.diskUsage; color: Theme.red; font.family: Theme.font; font.pixelSize: 13; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
                    }
                }
            }

            // 2. MIDDLECENTER: Sliders de Volumen y Brillo
            Rectangle {
                width: parent.width
                height: 82
                radius: 15
                color: Theme.bgAlt

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 28
                    spacing: 14

                    // Slider Volumen
                    Row {
                        width: parent.width
                        spacing: 14
                        Text {
                            text: ""
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 16
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            id: volBar
                            width: parent.width - 34
                            height: 8
                            radius: 4
                            color: Theme.bgMain
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: parent.width * (Math.min(acWindow.volumeVal, 100) / 100)
                                height: parent.height
                                radius: 4
                                color: Theme.green
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function setVol(mouseX) {
                                    var pct = Math.max(0, Math.min(100, Math.round((mouseX / volBar.width) * 100)))
                                    acWindow.volumeVal = pct
                                    Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100).toString()])
                                }
                                onPressed: mouse => setVol(mouse.x)
                                onPositionChanged: mouse => { if (pressed) setVol(mouse.x) }
                            }
                        }
                    }

                    // Slider Brillo
                    Row {
                        width: parent.width
                        spacing: 14
                        Text {
                            text: ""
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 16
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Rectangle {
                            id: briBar
                            width: parent.width - 34
                            height: 8
                            radius: 4
                            color: Theme.bgMain
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: parent.width * (Math.min(acWindow.brightVal, 100) / 100)
                                height: parent.height
                                radius: 4
                                color: Theme.green
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function setBri(mouseX) {
                                    var pct = Math.max(5, Math.min(100, Math.round((mouseX / briBar.width) * 100)))
                                    acWindow.brightVal = pct
                                    Quickshell.execDetached(["brightnessctl", "set", pct + "%"])
                                }
                                onPressed: mouse => setBri(mouse.x)
                                onPositionChanged: mouse => { if (pressed) setBri(mouse.x) }
                            }
                        }
                    }
                }
            }

            // 3. BOTTOMCENTER: Grid 3x3 de botones rápidos
            Rectangle {
                width: parent.width
                height: 190
                radius: 15
                color: Theme.bgAlt

                Grid {
                    anchors.centerIn: parent
                    columns: 3
                    spacing: 10

                    // Fila 1: WiFi, Bluetooth, NightLight
                    QuickButton {
                        icon: "󰤨"
                        activeState: acWindow.wifiEnabled
                        onClicked: {
                            Quickshell.execDetached(["rfkill", acWindow.wifiEnabled ? "block" : "unblock", "wifi"])
                            acWindow.wifiEnabled = !acWindow.wifiEnabled
                        }
                    }
                    QuickButton {
                        icon: ""
                        activeState: acWindow.btEnabled
                        onClicked: {
                            Quickshell.execDetached(["bluetoothctl", "power", acWindow.btEnabled ? "off" : "on"])
                            acWindow.btEnabled = !acWindow.btEnabled
                        }
                    }
                    QuickButton {
                        icon: ""
                        activeState: acWindow.nightEnabled
                        onClicked: {
                            if (acWindow.nightEnabled)
                                Quickshell.execDetached(["pkill", "-x", "hyprsunset"])
                            else
                                Quickshell.execDetached(["hyprsunset", "-t", "5000"])
                            acWindow.nightEnabled = !acWindow.nightEnabled
                        }
                    }

                    // Fila 2: Screenshot, Thunar, Settings
                    QuickButton {
                        icon: "󰹑"
                        onClicked: {
                            ShellState.activePopup = ""
                            Quickshell.execDetached(["niri", "msg", "action", "screenshot"])
                        }
                    }
                    QuickButton {
                        icon: ""
                        onClicked: {
                            ShellState.activePopup = ""
                            Quickshell.execDetached(["thunar"])
                        }
                    }
                    QuickButton {
                        icon: ""
                        onClicked: {
                            ShellState.activePopup = ""
                            Quickshell.execDetached(["cinnamon-settings"])
                        }
                    }

                    // Fila 3: Modo Powerbank, VS Code, Actualizar Arch
                    QuickButton {
                        icon: acWindow.powerbankEnabled ? "󰂄" : "󱊣"
                        activeState: acWindow.powerbankEnabled
                        onClicked: {
                            powerbankToggleProc.running = false
                            powerbankToggleProc.running = true
                        }
                    }
                    QuickButton {
                        icon: "󰨞"
                        onClicked: {
                            ShellState.activePopup = ""
                            Quickshell.execDetached(["code"])
                        }
                    }
                    QuickButton {
                        icon: ""
                        onClicked: {
                            ShellState.activePopup = ""
                            Quickshell.execDetached(["alacritty", "-e", "sh", "-c", "sudo pacman -Syu; exec zsh"])
                        }
                    }
                }
            }

            // 4. POWERMENU: Apagar, Reiniciar, Bloquear, Salir de Niri
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6

                PowerBtn { icon: ""; accent: Theme.red;    cmd: ["systemctl", "poweroff"] }
                PowerBtn { icon: ""; accent: Theme.blue;   cmd: ["systemctl", "reboot"] }
                PowerBtn { icon: ""; accent: Theme.green;  cmd: ["hyprlock"] }
                PowerBtn { icon: "󰈆"; accent: Theme.yellow; cmd: ["niri", "msg", "action", "quit"] }
            }
        }
    }

    component QuickButton: Rectangle {
        property string icon: ""
        property bool activeState: false
        signal clicked()

        width: 82
        height: 48
        radius: 16
        color: activeState ? (ma.containsMouse ? Theme.bgMain : Theme.red) : (ma.containsMouse ? Theme.red : Theme.bgMain)

        Behavior on color { ColorAnimation { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text: parent.icon
            color: parent.activeState ? (ma.containsMouse ? Theme.green : Theme.bgMain) : (ma.containsMouse ? Theme.bgMain : Theme.green)
            font.family: Theme.font
            font.pixelSize: 20
        }

        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component PowerBtn: Rectangle {
        property string icon: ""
        property color accent: Theme.red
        property var cmd: []

        width: 70
        height: 44
        radius: 12
        color: pma.containsMouse ? accent : Theme.bgAlt

        Behavior on color { ColorAnimation { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text: parent.icon
            color: pma.containsMouse ? Theme.bgMain : parent.accent
            font.family: Theme.font
            font.pixelSize: 20
            font.bold: true
        }

        MouseArea {
            id: pma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                ShellState.activePopup = ""
                Quickshell.execDetached(parent.cmd)
            }
        }
    }
}