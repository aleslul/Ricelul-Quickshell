import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "../.."

PanelWindow {
    id: calWindow
    visible: ShellState.activePopup === "calendar"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-calendar"
    WlrLayershell.exclusiveZone: -1

    anchors {
        top: true
        left: true
    }
    margins {
        top: 62
        left: 65
    }

    width: 620
    height: 380
    color: "transparent"

    property var currentDate: new Date()
    property int currentYear: currentDate.getFullYear()
    property int currentMonth: currentDate.getMonth()
    property int selectedDay: currentDate.getDate()

    property var eventList: []

    function getSelectedDateString() {
        var m = currentMonth + 1
        var mStr = m < 10 ? "0" + m : "" + m
        var dStr = selectedDay < 10 ? "0" + selectedDay : "" + selectedDay
        return currentYear + "-" + mStr + "-" + dStr
    }

    Process {
        id: fetchEventsProc
        command: ["python3", "/home/aleslul/.config/quickshell/components/popups/calendar_sync.py", calWindow.getSelectedDateString()]
        running: false
        stdout: SplitParser {
            onRead: data => {
                try {
                    var parsed = JSON.parse(data.trim())
                    if (Array.isArray(parsed)) {
                        calWindow.eventList = parsed
                    }
                } catch(e) {
                    calWindow.eventList = [{"title": "Sin eventos", "time": "--:--"}]
                }
            }
        }
    }

    // Forzar la recarga del proceso cuando se abre el popup o cambian el día/mes
    onVisibleChanged: if (visible) { fetchEventsProc.running = false; fetchEventsProc.running = true; }
    onSelectedDayChanged: if (visible) { fetchEventsProc.running = false; fetchEventsProc.running = true; }
    onCurrentMonthChanged: if (visible) { fetchEventsProc.running = false; fetchEventsProc.running = true; }

    readonly property var monthNames: [
        "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
        "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
    ]

    function daysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate()
    }

    function firstDayOffset(year, month) {
        var d = new Date(year, month, 1).getDay()
        return d === 0 ? 6 : d - 1
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bgMain
        radius: 18
        border.width: 2
        border.color: Theme.bgAlt

        Row {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 16

            // --- SECCIÓN IZQUIERDA: CALENDARIO ---
            Column {
                width: 320
                spacing: 12

                Row {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        width: 30; height: 30; radius: 8; color: Theme.bgAlt
                        Text { anchors.centerIn: parent; text: "󰁍"; color: Theme.white; font.family: Theme.font }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (calWindow.currentMonth === 0) {
                                    calWindow.currentMonth = 11; calWindow.currentYear--
                                } else { calWindow.currentMonth-- }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 80; height: 30; radius: 8; color: Theme.bgAlt
                        Text {
                            anchors.centerIn: parent
                            text: calWindow.monthNames[calWindow.currentMonth] + " " + calWindow.currentYear
                            color: Theme.yellow
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: 30; height: 30; radius: 8; color: Theme.bgAlt
                        Text { anchors.centerIn: parent; text: "󰁔"; color: Theme.white; font.family: Theme.font }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (calWindow.currentMonth === 11) {
                                    calWindow.currentMonth = 0; calWindow.currentYear++
                                } else { calWindow.currentMonth++ }
                            }
                        }
                    }
                }

                Row {
                    spacing: 10
                    Repeater {
                        model: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sa", "Do"]
                        Text {
                            width: 36; horizontalAlignment: Text.AlignHCenter
                            text: modelData; color: Theme.red; font.family: Theme.font; font.pixelSize: 12; font.bold: true
                        }
                    }
                }

                Grid {
                    columns: 7
                    spacing: 8

                    Repeater {
                        model: 42
                        Rectangle {
                            required property int index
                            property int offset: calWindow.firstDayOffset(calWindow.currentYear, calWindow.currentMonth)
                            property int totalDays: calWindow.daysInMonth(calWindow.currentYear, calWindow.currentMonth)
                            property int dayNum: index - offset + 1
                            property bool isValid: dayNum >= 1 && dayNum <= totalDays
                            property bool isToday: isValid && dayNum === currentDate.getDate() && calWindow.currentMonth === currentDate.getMonth() && calWindow.currentYear === currentDate.getFullYear()
                            property bool isSelected: isValid && dayNum === calWindow.selectedDay

                            width: 36
                            height: 36
                            radius: 10
                            color: isSelected ? Theme.blue : (isToday ? Theme.bgAlt : "transparent")
                            border.width: isToday && !isSelected ? 1 : 0
                            border.color: Theme.yellow

                            Column {
                                anchors.centerIn: parent
                                spacing: 2

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: parent.parent.isValid ? parent.parent.dayNum : ""
                                    color: parent.parent.isSelected ? Theme.bgMain : Theme.white
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.bold: parent.parent.isToday || parent.parent.isSelected
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (parent.isValid) calWindow.selectedDay = parent.dayNum
                                }
                            }
                        }
                    }
                }
            }

            // --- SECCIÓN DERECHA: AGENDA Y EVENTOS ---
            Rectangle {
                width: 242
                height: parent.height
                radius: 12
                color: Theme.bgAlt

                Column {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    Text {
                        text: "Eventos del " + calWindow.selectedDay + " de " + calWindow.monthNames[calWindow.currentMonth]
                        color: Theme.yellow
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.bold: true
                    }

                    ListView {
                        width: parent.width
                        height: 190
                        model: calWindow.eventList
                        clip: true
                        spacing: 6
                        delegate: Rectangle {
                            width: parent.width; height: 42
                            color: Theme.bgMain; radius: 8
                            Row {
                                anchors.fill: parent; anchors.margins: 8; spacing: 8
                                Text { text: "•"; color: Theme.green; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    Text { text: modelData.title; color: Theme.white; font.pixelSize: 11; font.bold: true; width: 180; elide: Text.ElideRight }
                                    Text { text: modelData.time; color: Theme.blue; font.pixelSize: 10 }
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width; height: 32; radius: 8; color: Theme.green
                        Text {
                            anchors.centerIn: parent
                            text: "+ Agregar Evento"
                            color: Theme.bgMain
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.bold: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var titleText = "Tarea Quickshell (" + calWindow.selectedDay + "/" + (calWindow.currentMonth + 1) + ")"
                                var dateStr = calWindow.getSelectedDateString()
                                Quickshell.execDetached(["python3", "/home/aleslul/.config/quickshell/components/popups/calendar_sync.py", "--add", titleText, dateStr])
                                fetchEventsProc.running = false
                                fetchEventsProc.running = true
                            }
                        }
                    }
                }
            }
        }
    }
}