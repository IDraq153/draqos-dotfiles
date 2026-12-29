.pragma library

// Busqueda del lanzador: que coincide y en que orden.

// Minusculas y sin tildes, para que "musica" encuentre "Música"
function normalize(text) {
    return String(text ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
}

function words(query) {
    return normalize(query).split(/\s+/).filter(w => w !== "");
}

// Todas las letras de word, en orden, dentro de text: "ffx" en "firefox"
function subsequence(word, text) {
    let i = 0;
    for (const c of text)
        if (c === word[i] && ++i === word.length) return true;
    return false;
}

function atWordStart(word, text) {
    for (let i = text.indexOf(word); i >= 0; i = text.indexOf(word, i + 1))
        if (i === 0 || !/[a-z0-9]/.test(text[i - 1])) return true;
    return false;
}

// Puntos de una palabra; 0 si no aparece. name y extra ya normalizados
function wordScore(word, name, extra) {
    if (name === word) return 100;
    if (name.startsWith(word)) return 90;
    if (atWordStart(word, name)) return 75;
    if (name.includes(word)) return 55;
    if (atWordStart(word, extra)) return 40;
    if (extra.includes(word)) return 25;
    if (word.length >= 3 && name[0] === word[0] && subsequence(word, name)) return 10;
    return 0;
}

// Elementos { name, extra, uses } que tienen todas las palabras, mejores primero.
// Sin texto se respeta el orden de llegada. Lo que mas se abre sube un poco, sin pasar por encima de una coincidencia mejor.
function rank(items, query, limit) {
    const list = words(query);
    const found = [];
    for (const item of items) {
        let points = 0;
        for (const w of list) {
            const s = wordScore(w, item.name, item.extra);
            if (s === 0) { points = -1; break; }
            points += s;
        }
        if (points < 0) continue;
        if (list.length > 0) points /= list.length;
        found.push({ item: item, order: found.length, points: points + Math.min(14, 4 * Math.log2(1 + (item.uses ?? 0))) });
    }
    found.sort((a, b) => b.points - a.points
        || (list.length > 0 ? a.item.name.length - b.item.name.length : 0)
        || a.order - b.order);     // el sort de QML no conserva el orden en los empates
    return found.slice(0, limit).map(f => f.item);
}

const accents = { a: "[aáàäâã]", e: "[eéèëê]", i: "[iíìïî]", o: "[oóòöôõ]", u: "[uúùüû]", n: "[nñ]", c: "[cç]" };

// Expresion regular de fd para una palabra, con o sin tildes
function pattern(word) {
    return word.replace(/[\\^$.*+?()[\]{}|]/g, "\\$&").replace(/[aeiounc]/g, c => accents[c]);
}

// Argumentos de fd. Sin palabras lista la carpeta personal.
function fdArgs(query, home) {
    const list = words(query);
    const args = ["fd", "--absolute-path", "--color=never", "--ignore-case",
        "--exclude=node_modules", "--exclude=__pycache__"];
    if (list.length === 0) return args.concat(["--max-depth=1", "--", ".", home]);
    args.push("--max-results=400");
    // Lo oculto solo si se pide: ".config" o ".bashrc"
    if (list.some(w => w.startsWith(".") || w.includes("/.")))
        args.push("--hidden", "--exclude=.git", "--exclude=.cache");
    if (list.some(w => w.includes("/"))) args.push("--full-path");
    for (const w of list.slice(1)) args.push("--and=" + pattern(w));
    return args.concat(["--", pattern(list[0]), home]);
}

// Lineas de fd a archivos, los mejores primero: por nombre y menos profundos
function files(output, query, home, limit) {
    const items = [];
    for (const line of output.split("\n")) {
        if (line === "") continue;
        const folder = line.endsWith("/");
        const path = folder ? line.slice(0, -1) : line;
        const cut = path.lastIndexOf("/");
        const parent = path.slice(0, cut) || "/";
        items.push({
            path: path, folder: folder, title: path.slice(cut + 1),
            parent: parent === home ? "~" : parent.startsWith(home + "/") ? "~" + parent.slice(home.length) : parent
        });
    }
    const list = words(query);
    const points = new Map();
    for (const f of items) {
        const name = normalize(f.title);
        let p = list.length === 0 && f.folder ? 100 : 0;
        for (const w of list) p += wordScore(w, name, "") / list.length;
        points.set(f, p - 3 * f.path.split("/").length);
    }
    items.sort((a, b) => points.get(b) - points.get(a) || a.title.localeCompare(b.title));
    return items.slice(0, limit);
}
