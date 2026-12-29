pragma Singleton

// Clima de open-meteo.com (gratis y sin cuenta). Solo se le envia el nombre de la
// ciudad: el de config.json o, si esta vacio, el de la zona horaria del sistema.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property bool ready: current !== null && Config.weatherEnabled
    property var current: null           // { temp, feels, humidity, wind, text, icon }
    property var days: []                // [{ date, text, icon, max, min }]
    property string place: ""
    property var spot: null              // latitud y longitud de la ciudad
    property string zone: ""             // America/Lima
    property bool zoneKnown: false
    readonly property string city: Config.weatherCity || zone.split("/").pop().replace(/_/g, " ")

    onCityChanged: { spot = null; current = null; refreshSoon.restart(); }

    // Codigos WMO que usa open-meteo
    function describe(code, day) {
        if (code === 0) return { text: "Despejado", icon: day ? "sunny" : "clearNight" };
        if (code <= 2) return { text: "Parcialmente nublado", icon: day ? "partlyCloudy" : "partlyCloudyNight" };
        if (code === 3) return { text: "Nublado", icon: "cloudy" };
        if (code <= 48) return { text: "Niebla", icon: "fog" };
        if (code <= 57) return { text: "Llovizna", icon: "rainy" };
        if (code <= 67) return { text: "Lluvia", icon: "rainy" };
        if (code <= 77) return { text: "Nieve", icon: "snowy" };
        if (code <= 82) return { text: "Chubascos", icon: "pouring" };
        if (code <= 86) return { text: "Nieve", icon: "snowy" };
        return { text: "Tormenta", icon: "storm" };
    }

    function get(url, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { retry.restart(); return; }
            try { done(JSON.parse(xhr.responseText)); } catch (e) { console.warn("clima:", e); retry.restart(); }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function refresh() {
        if (!Config.weatherEnabled || !zoneKnown || city === "") return;
        const asked = city;
        if (spot) { forecast(asked); return; }
        get("https://geocoding-api.open-meteo.com/v1/search?count=10&language=es&name=" + encodeURIComponent(asked), r => {
            if (asked !== city) return;
            const found = r.results ?? [];
            // Si hay varias con ese nombre, la que comparte zona horaria con el equipo
            const best = found.find(c => c.timezone === zone) ?? found[0];
            if (!best) { console.warn("clima: no se encontro la ciudad", asked); return; }
            spot = { lat: best.latitude, lon: best.longitude };
            place = best.name;
            forecast(asked);
        });
    }

    function forecast(asked) {
        get("https://api.open-meteo.com/v1/forecast?latitude=" + spot.lat + "&longitude=" + spot.lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=4", r => {
            if (asked !== city) return;
            const c = r.current;
            current = Object.assign(describe(c.weather_code, c.is_day === 1), {
                temp: Math.round(c.temperature_2m), feels: Math.round(c.apparent_temperature),
                humidity: c.relative_humidity_2m, wind: Math.round(c.wind_speed_10m)
            });
            days = r.daily.time.map((t, i) => Object.assign(describe(r.daily.weather_code[i], true), {
                date: new Date(t + "T12:00:00"),
                max: Math.round(r.daily.temperature_2m_max[i]), min: Math.round(r.daily.temperature_2m_min[i])
            }));
        });
    }

    Timer { id: refreshSoon; interval: 200; onTriggered: root.refresh() }
    Timer { id: retry; interval: 300000; onTriggered: root.refresh() }
    Timer { interval: 1800000; running: root.zoneKnown; repeat: true; onTriggered: root.refresh() }

    Process {
        running: true
        command: ["readlink", "/etc/localtime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.trim().match(/zoneinfo\/(.+)$/)?.[1] ?? "";
                // UTC y similares no son una ciudad
                root.zone = m.includes("/") && !m.startsWith("Etc/") ? m : "";
                root.zoneKnown = true;
                refreshSoon.restart();
            }
        }
    }
}
