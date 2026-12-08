import QtQuick
import Quickshell
import "../../.."

Rectangle {
    implicitWidth: wsRow.implicitWidth + 16
    implicitHeight: 30
    radius: 15
    color: Theme.bgAlt

    Row {
        id: wsRow
        anchors.centerIn: parent
        spacing: 6

        // Fijamos el modelo en 10 para dibujar siempre los workspaces del 1 al 10
        Repeater {
            model: 10

            Rectangle {
                // index va de 0 a 9, así que sumamos 1 para tener del 1 al 10
                readonly property int wsIdx: index + 1

                // Buscamos si este workspace (1..10) existe actualmente en Niri
                readonly property var wsData: {
                    for (var i = 0; i < ShellState.workspaces.length; i++) {
                        if (ShellState.workspaces[i].idx === wsIdx) {
                            return ShellState.workspaces[i]
                        }
                    }
                    return null
                }

                // Estados: Activo (Amarillo), Con ventanas (Azul), Vacío/Persistente (Morado)
                readonly property bool isActive: wsData ? (wsData.is_active === true) : false
                readonly property bool hasWindows: wsData ? (wsData.active_window_id !== null) : false

                width: isActive ? 38 : 20
                height: 20
                radius: 15
                color: isActive ? Theme.yellow : (hasWindows ? Theme.blue : Theme.purpleLight)
                anchors.verticalCenter: parent.verticalCenter

                // Animación elástica idéntica a tu Waybar
                Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: 200 } }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", wsIdx.toString()])
                    }
                }
            }
        }
    }
}