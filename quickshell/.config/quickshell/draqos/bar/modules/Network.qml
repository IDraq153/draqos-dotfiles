import qs.services
import qs.components

BarButton {
    icon: Net.icon
    panel: "controlcenter"
    fallback: ["kitty", "nmtui"]
    onHoveredChanged: if (hovered) Net.refreshIp()
    tooltip: {
        const lines = [Net.name];
        if (Net.wifi && !Net.wired) lines.push("Señal: " + Math.round(Net.signalStrength * 100) + "%");
        if (Net.ip) lines.push("IP: " + Net.ip);
        return lines.join("\n");
    }
}
