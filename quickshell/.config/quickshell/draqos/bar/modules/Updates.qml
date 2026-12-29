import qs.theme
import qs.services
import qs.components

// Solo aparece cuando hay actualizaciones (services/Updates.qml). Se pone amarillo
// si antes hay que leer una noticia de Arch (services/News.qml).
BarButton {
    readonly property bool warn: News.pending.length > 0
    shown: Updates.total > 0
    icon: warn ? "alert" : "updates"
    iconColor: warn ? Theme.yellow : Theme.primary
    text: Updates.total
    panel: "sysinfo"
    tooltip: "Actualizaciones pendientes\npacman: " + Updates.pacman + "\nAUR: " + Updates.aur
        + (warn ? "\nHay noticias por leer antes de actualizar" : "")
}
