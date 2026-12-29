import Quickshell
import qs.theme
import qs.services
import qs.components

BarButton {
    icon: Notifs.silenced ? "bellOff" : Notifs.unread > 0 ? "bellBadge" : "bell"
    iconColor: Notifs.unread > 0 ? Theme.primary : Theme.text
    panel: "notifications"
    fallback: ["makoctl", "restore"]
    tooltip: panelReady ? "Notificaciones" : "Clic: ver la última notificación\nClic derecho: cerrar todas"
    onRightClicked: if (!panelReady) Quickshell.execDetached(["makoctl", "dismiss", "--all"])
}
