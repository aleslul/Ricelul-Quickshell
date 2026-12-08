pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Control de menús contextuales (exclusivos entre sí)
    property string activePopup: ""

    function togglePopup(name) {
        if (activePopup === name) {
            activePopup = ""
        } else {
            activePopup = name
        }
    }

    // Estado en vivo de Niri
    property var workspaces: []
    property string activeWindowTitle: ""
    property string kbLayout: "English"

    // Proceso que actualiza la lista de workspaces y ventanas
    property var refreshNiri: Process {
        command: ["sh", "-c", "echo 'WS:'$(niri msg -j workspaces); echo 'WIN:'$(niri msg -j focused-window)"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("WS:")) {
                    try {
                        var list = JSON.parse(line.substring(3))
                        list.sort((a, b) => a.idx - b.idx)
                        root.workspaces = list
                    } catch (e) {}
                } else if (line.startsWith("WIN:")) {
                    try {
                        var win = JSON.parse(line.substring(4))
                        root.activeWindowTitle = win && win.app_id ? win.app_id : ""
                    } catch (e) {
                        root.activeWindowTitle = ""
                    }
                }
            }
        }
    }

    // Escucha eventos de Niri en tiempo real (0 retraso)
    property var niriStream: Process {
        command: ["niri", "msg", "-j", "event-stream"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                try {
                    var ev = JSON.parse(line)
                    if (ev.WorkspacesChanged || ev.WorkspaceActivated || ev.WindowFocusChanged || ev.WindowOpenedOrChanged || ev.WindowClosed) {
                        root.refreshNiri.running = true
                    }
                    if (ev.KeyboardLayoutsChanged) {
                        var idx = ev.KeyboardLayoutsChanged.keyboard_layouts.current_idx
                        root.kbLayout = (idx === 0) ? "English" : "Español"
                    }
                    if (ev.KeyboardLayoutSwitched) {
                        root.kbLayout = (ev.KeyboardLayoutSwitched.idx === 0) ? "English" : "Español"
                    }
                } catch (e) {}
            }
        }
    }
}