import qs.theme
import qs.services
import qs.components

// Solo aparece cuando hay actualizaciones (services/Updates.qml)
BarButton {
    shown: Updates.total > 0
    icon: "updates"
    iconColor: Theme.primary
    text: Updates.total
    panel: "sysinfo"
    tooltip: "Actualizaciones pendientes\npacman: " + Updates.pacman + "\nAUR: " + Updates.aur
}
