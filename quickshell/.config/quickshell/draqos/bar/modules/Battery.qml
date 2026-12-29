import qs.theme
import qs.services
import qs.components

BarButton {
    shown: Battery.present
    handled: true
    icon: Battery.icon
    iconColor: Battery.critical ? Theme.red : Battery.low ? Theme.yellow : Battery.charging ? Theme.green : Theme.text
    text: Battery.percent + "%"
    tooltip: {
        const lines = [Battery.statusText];
        const m = Battery.minutes;
        if (m > 0) lines.push((Battery.charging ? "Llena en " : "Quedan ") + Math.floor(m / 60) + " h " + (m % 60) + " min");
        if (Battery.watts > 0) lines.push("Potencia: " + Battery.watts.toFixed(1) + " W");
        if (Battery.health > 0) lines.push("Salud: " + Battery.health + "%");
        return lines.join("\n");
    }
}
