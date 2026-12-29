pragma Singleton

// Noticias de archlinux.org. "pending" son las que piden intervencion manual, son
// posteriores a la ultima actualizacion completa y no se han marcado como leidas.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var items: []               // [{ title, link, date, summary, important }]
    property bool failed: false
    property var read: []                // enlaces marcados como leidos
    readonly property var pending: items.filter(n => n.important && !read.includes(n.link)
        && (!Machine.lastUpgrade || n.date > Machine.lastUpgrade))

    function refresh() { fetch.running = true; }
    function markRead() {
        // Basta con recordar las que siguen en el canal
        const now = items.map(n => n.link);
        read = [...read.filter(l => now.includes(l)), ...pending.map(n => n.link)];
        store.setText(JSON.stringify(read));
    }

    function plain(html) {
        const names = { lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " ", amp: "&" };
        const decode = s => s.replace(/&(#x[0-9a-f]+|#\d+|\w+);/gi, (all, e) => {
            if (e[0] !== "#") return names[e] ?? all;
            return String.fromCodePoint(e[1].toLowerCase() === "x" ? parseInt(e.slice(2), 16) : Number(e.slice(1)));
        });
        // El canal trae el HTML escapado: primero se recupera y luego se quitan las etiquetas
        return decode(decode(html).replace(/<[^>]*>/g, " ")).replace(/\s+/g, " ").trim();
    }
    function parse(xml) {
        const tag = (s, t) => s.match(new RegExp("<" + t + "[^>]*>([\\s\\S]*?)</" + t + ">"))?.[1] ?? "";
        return xml.split("<item>").slice(1).map(s => {
            const title = plain(tag(s, "title"));
            const body = plain(tag(s, "description"));
            return {
                title: title, link: plain(tag(s, "link")), date: new Date(tag(s, "pubDate")),
                summary: body.slice(0, 300),
                important: /manual(ly)? interven|interven\w+ (is |may be )?(required|needed)|breaking change|action (is )?required/i.test(title + " " + body)
            };
        }).filter(n => n.link.startsWith("https://"));
    }

    Process {
        id: fetch
        command: ["curl", "-fsSL", "-m", "20", "https://archlinux.org/feeds/news/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = root.parse(text);
                root.failed = found.length === 0;
                if (!root.failed) root.items = found;
            }
        }
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/draqos/noticias-leidas.json"
        printErrors: false
        onLoaded: {
            try { root.read = JSON.parse(text()); } catch (e) { console.warn("noticias-leidas.json no es valido:", e); }
        }
    }
}
