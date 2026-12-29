pragma Singleton

// Servidor de notificaciones, en lugar de mako. Los avisos salen en
// notifications/NotificationPopups.qml y quedan en la lista del panel hasta que
// se descartan. Si mako sigue abierto, este espera y toma el relevo al cerrarse.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    readonly property int maxStored: 60
    readonly property int unread: unreadIds.length
    property alias silenced: saved.silenced
    property var unreadIds: JSON.parse(saved.unreadIds)
    property var times: JSON.parse(saved.times)   // id -> hora de llegada, en ms
    onUnreadIdsChanged: saved.unreadIds = JSON.stringify(unreadIds)
    onTimesChanged: saved.times = JSON.stringify(times)
    property var popups: []              // avisos a la vista, el mas nuevo primero
    // Todas las guardadas, la mas nueva primero
    readonly property var list: [...server.trackedNotifications.values]
        .sort((a, b) => (times[b.id] ?? 0) - (times[a.id] ?? 0) || b.id - a.id)

    readonly property bool panelOpen: Panels.current === "notifications"
    onPanelOpenChanged: if (panelOpen) { unreadIds = []; hideAll(); }

    // Cuanto se ve un aviso, en ms; 0 es hasta que lo cierres
    function duration(n) {
        if (n.expireTimeout > 0) return Math.max(1500, n.expireTimeout);
        return n.expireTimeout === 0 || n.urgency === NotificationUrgency.Critical ? 0 : 5000;
    }

    function arrived(n) {
        times = Object.assign({}, times, { [n.id]: Date.now() });
        if (panelOpen) return;
        if (!n.transient && !unreadIds.includes(n.id)) unreadIds = [...unreadIds, n.id];
        if (silenced && n.urgency !== NotificationUrgency.Critical) return;
        if (!popups.includes(n)) popups = [n, ...popups];
    }
    function forget(n) {
        popups = popups.filter(p => p !== n);
        unreadIds = unreadIds.filter(id => id !== n.id);
        const t = Object.assign({}, times);
        delete t[n.id];
        times = t;
    }

    // Se acabo el tiempo: deja de verse, pero sigue en la lista
    function hide(n) {
        popups = popups.filter(p => p !== n);
        if (n.transient) n.expire();
    }
    function hideAll() { for (const n of popups) hide(n); }
    function clear() { for (const n of list) n.dismiss(); }

    // Pulsar el aviso hace lo que la app pidio, o solo lo descarta
    function activate(n) {
        const action = n.actions.find(a => a.identifier === "default");
        if (!action) { n.dismiss(); return; }
        action.invoke();
        if (n.resident) hide(n);
    }

    // Se conservan al recargar la configuracion. Como texto, porque las listas y
    // objetos de JavaScript no pasan de una carga a la siguiente.
    PersistentProperties {
        id: saved
        reloadableId: "notifs"
        property bool silenced: false
        property string unreadIds: "[]"
        property string times: "{}"
        onLoaded: { root.unreadIds = JSON.parse(unreadIds); root.times = JSON.parse(times); }
    }

    NotificationServer {
        id: server
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true
        onNotification: n => {
            if (n.lastGeneration) { n.tracked = true; return; }
            const wanted = !n.transient || !(root.silenced || root.panelOpen) || n.urgency === NotificationUrgency.Critical;
            if (!wanted) return;
            n.tracked = true;
            root.arrived(n);
            if (root.list.length > root.maxStored) root.list[root.list.length - 1].expire();
        }
    }

    // Una app puede cambiar un aviso ya mostrado (una descarga, por ejemplo)
    Instantiator {
        model: server.trackedNotifications
        Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { root.arrived(modelData); }
            function onBodyChanged() { root.arrived(modelData); }
            function onClosed() { root.forget(modelData); }
        }
    }

    // qs -c draqos ipc call notifs silence
    IpcHandler {
        target: "notifs"
        function silence(): bool { root.silenced = !root.silenced; return root.silenced; }
        function clear(): void { root.clear(); }
        function count(): int { return root.list.length; }
    }
}
