# Escritorio con Quickshell

Barra y paneles propios al estilo de Monolith, sobre Hyprland. Vive en el paquete de Stow `quickshell` y se ejecuta con `qs -c draqos`.

## Probarlo

Necesita `quickshell` y, para la letra nueva, `ttf-iosevka-nerd` (sin ella usa JetBrains Mono). Los dos están en los repositorios oficiales.

    sudo pacman -S --needed quickshell ttf-iosevka-nerd
    mkdir -p ~/.local/bin
    cd ~/draqos-dotfiles && stow quickshell
    ~/.local/bin/draqos-barra quickshell      # en una terminal del escritorio, no por SSH

El cambio es inmediato y se recuerda para el siguiente inicio de sesión.

## Volver a Waybar

    ~/.local/bin/draqos-barra waybar

También es inmediato y se recuerda, y mako vuelve a mostrar las notificaciones. Si Quickshell falta o su configuración tiene un error al iniciar sesión, arranca Waybar (con mako) solo. Si el escritorio no responde: `Ctrl + Alt + F2`, iniciar sesión y

    mkdir -p ~/.local/state/draqos && echo waybar > ~/.local/state/draqos/barra

## Ajustes diarios: config.json

`quickshell/.config/quickshell/draqos/config.json`. Se aplica al guardar.

| Clave | Qué hace |
| :--- | :--- |
| `idioma` | Idioma de las fechas (`es`, `es_PE`, `en`...) |
| `reloj24h` | `true` para 20:08, `false` para 8:08 PM |
| `espacios` | Cuántos espacios de trabajo se ven siempre |
| `clima.activo` | `false` quita el clima y no consulta internet |
| `clima.ciudad` | Vacío: la ciudad de la zona horaria. El nombre se envía a open-meteo.com |
| `dock.activo` | `false` quita el dock |
| `dock.autoocultar` | `true` lo esconde hasta llevar el ratón al borde de abajo |
| `dock.icono` | Tamaño de los iconos en píxeles |
| `dock.opacidad` | Opacidad del fondo, de 0 a 1 |
| `dock.fijadas` | Apps fijadas, por el nombre de su archivo `.desktop` |
| `actualizaciones.cadaHoras` | Cada cuántas horas se buscan actualizaciones y noticias. `0`: solo con el botón Buscar |
| `fondos.carpetas` | Dónde busca imágenes el selector de fondos, con sus subcarpetas |
| `barra` | Módulos y orden. Cada nombre es un archivo de `bar/modules/` |

### Dock

Clic abre la app o la trae al frente (otro clic pasa a su siguiente ventana), clic central abre otra y clic derecho muestra sus ventanas, sus acciones, "Fijar al dock" y "Cerrar". Fijar o quitar se guarda en `config.json`.

## Carpetas

| Carpeta | Contenido |
| :--- | :--- |
| `shell.qml` | Punto de entrada: barra, lista de paneles y órdenes `qs ipc` |
| `theme/` | `Theme` (colores, letra, medidas) e `Icons` (iconos por nombre) |
| `components/` | Piezas compartidas: `Label`, `Icon`, `Card`, `Clickable`, `IconButton`, `BarButton`, `Slider`, `Meter`, `Tooltip`, `Popout`, `Panel` |
| `services/` | Datos: `Config`, `Panels`, `SysInfo`, `Audio`, `Net`, `Battery`, `Brightness`, `Media`, `Weather`, `Updates`, `News`, `Machine`, `Notifs`, `Awake` |
| `bar/` | La isla y sus módulos |
| `dock/` | El dock: `Dock` (ventana), `DockItem`, `DockMenu`, `DockTip` y `DockApps` (datos) |
| `sysinfo/` | Panel "Mi equipo" |
| `wallpapers/` | Selector de fondos (Super + W) |
| `lienzo/` | La cámara del lienzo: la vista alejada (Super + Tab) y el viaje entre ventanas (Alt + Tab, dock). Tapa las ventanas con sus miniaturas, mueve una sola vista (`camera.js`) y las de verdad se colocan debajo. Mover ventanas lo hace `hypr/.config/hypr/lienzo.lua`, que le habla con eventos `lienzo ...`; ajustes al principio de ese archivo |
| `session/` | Menú de apagado. Sirve de ejemplo de panel |
| `launcher/` | El lanzador: `Launcher` (panel), `ResultRow`, `FileSearch` (fd), `LauncherData` (usos y listas), `search.js` (orden de resultados), `abrir.sh` y `emojis.json` |
| `controlcenter/` | Centro de control: `Tile` (control rápido), páginas de Wi-Fi y Bluetooth, `Monitor` |
| `notifications/` | Avisos arriba a la derecha y panel con la lista |
| `scripts/` | `sensores.sh`: GPU y temperaturas |

## Lanzador

`Super + Espacio` o el botón de buscar de la barra. Con Waybar puesta, el mismo atajo abre fuzzel. `Super + R` sigue abriendo fuzzel siempre.

| Categoría | Entrar escribiendo | Enter | Ctrl + Enter |
| :--- | :--- | :--- | :--- |
| Todo | | Abre la app, acción o archivo | |
| Comandos | `>` | Lo ejecuta en kitty, que queda abierta | Lo ejecuta sin terminal |
| Emojis | `:` | Lo copia al portapapeles | |
| Archivos | `/` | Lo abre (texto y código, en nvim) | Abre su carpeta |

`Tab` cambia de categoría y borrar con el texto vacío vuelve a Todo. No hace falta escribir tildes. Los archivos se buscan en la carpeta personal; los ocultos, solo si la palabra empieza con punto (`/.bashrc`).

Lo que más se usa sube en la lista. Se guarda en `~/.local/state/draqos/lanzador.json` (borrarlo lo reinicia). Los comandos escritos no se guardan.

Necesita `fd` para los archivos, `wl-clipboard` para copiar y `noto-fonts-emoji` para ver los emojis, los tres en los repositorios oficiales:

    sudo pacman -S --needed fd wl-clipboard noto-fonts-emoji

`emojis.json` sale de emojibase-data 18.0.0 (licencia MIT), con nombres en español y palabras de búsqueda en español e inglés.

## Mi equipo

Se abre con Super+I, desde el aviso de actualizaciones de la barra o con `qs -c draqos ipc call panel toggle sysinfo`. Enter actualiza, Tab cambia de botón y Escape cierra. Necesita `pacman-contrib` (repositorio oficial); si falta, el panel ofrece instalarlo.

Nada se actualiza ni se borra solo:

- **Buscar** solo consulta. `checkupdates` usa una copia aparte de la base de datos de pacman. Para el AUR se envían a aur.archlinux.org los nombres de los paquetes instalados desde ahí. Los `-git` solo aparecen si cambia su versión publicada.
- **Actualizar** abre kitty con `sudo pacman -Syu`, donde se ve todo y se escribe la contraseña. Si termina bien sigue con `paru` o `yay`; sin ninguno de los dos, escribe las órdenes para hacerlo a mano. Al final avisa de archivos `.pacnew` y de si falta reiniciar.
- **Noticias**: si una noticia de archlinux.org pide intervención manual y es posterior a la última actualización completa, sale destacada y "Actualizar" pide confirmar. "Ya las leí" la descarta.
- **Limpiar** abre kitty y pregunta antes de cada paso: guarda las 2 últimas versiones de cada paquete en la caché y muestra los huérfanos antes de quitarlos.

Las mismas acciones desde una terminal: `~/.local/bin/draqos-mantenimiento actualizar | limpiar | buscar | estado`.

La GPU NVIDIA solo se muestra como dormida o activa: leer sus sensores la despertaría.

## Centro de control (Super + C)

- Wi-Fi y Bluetooth: clic enciende o apaga; la flecha (o clic derecho) abre la lista. Buscan solo mientras la lista está abierta. La clave del Wi-Fi se entrega a NetworkManager y no se guarda en este repo. Las redes de empresa (usuario y clave) abren `nmtui`.
- Bluetooth sale como "No disponible" si el servicio está apagado: `sudo systemctl enable --now bluetooth`. Los teclados que piden un código se emparejan con `bluetoothctl`.
- Siempre activa: impide el bloqueo por inactividad de hypridle. No impide suspender.
- Capturar: lo mismo que `Super + O`.
- Monitor: la GPU que se mide es la integrada (AMD). De la NVIDIA solo se ve si está dormida o despierta, porque leer su uso o temperatura la despertaría y gastaría batería.

Para otro control rápido, agregar un `Tile` en el `Grid` de `ControlCenter.qml`.

## Notificaciones (Super + N)

- Clic en un aviso: lo abre. Clic derecho o la X: lo descarta. Con el ratón encima no se va.
- Duran 5 segundos, o lo que pida la app; las urgentes esperan a que las cierres. Después quedan en el panel (las últimas 60) hasta borrarlas o cerrar sesión.
- "No molestar" las guarda sin mostrarlas, salvo las urgentes.
- `qs -c draqos ipc call notifs silence` cambia "No molestar"; `notifs clear` las borra todas.

Solo un programa puede mostrar notificaciones, así que `draqos-barra` cierra mako al usar Quickshell y lo abre al volver a Waybar.

## Agregar un panel

1. Crear `mipanel/MiPanel.qml`:

        import QtQuick
        import qs.theme
        import qs.components
        import qs.services

        Panel {
            name: "mipanel"
            Column {
                focus: true
                Label { text: "Hola" }
            }
        }

2. En `shell.qml`, agregar `import qs.mipanel` y `MiPanel {}` junto a `SessionPanel {}`.
3. Se abre con `Panels.toggle("mipanel")` o `qs -c draqos ipc call panel toggle mipanel`. Un atajo en `hyprland.lua`:

        hl.bind(mainMod .. " + W", hl.dsp.exec_cmd("qs -c draqos ipc call panel toggle mipanel"))

`Panel` ya pone el fondo oscurecido, la tarjeta, la animación, Escape y cerrar al pulsar fuera. El contenido solo existe mientras está abierto, así que lo que deba durar va en un servicio.

`Popout` es el desplegable de los botones de la barra: alto máximo 560 (`maxHeight`). No cambies el tamaño de una ventana recién abierta; usa una fija y `mask`, como hace `Popout`.

Una ventana que siempre se ve, como el dock, no usa `Panel`: es un `PanelWindow` dentro de un `Variants`, igual que `bar/Bar.qml`.

### Paneles que ya existen

| Nombre | Atajo | Botón de la barra |
| :--- | :--- | :--- |
| `launcher` | Super + Espacio | Buscador |
| `controlcenter` | Super + C | Centro de control y red |
| `notifications` | Super + N | Campana |
| `sysinfo` | Super + I | Aviso de actualizaciones |
| `wallpapers` | Super + W | |
| `session` | | Apagado |

Solo hay uno abierto a la vez: abrir otro cierra el anterior.

## Agregar un módulo a la barra

Crear `bar/modules/MiModulo.qml` con un `BarButton` y poner `"MiModulo"` en la lista `barra` de `config.json`. Propiedades que la barra entiende: `shown` (`false` lo oculta) y `screen` (si se declara, recibe la pantalla).

Los avisos que ya esperan datos: `Updates.pacman` y `Updates.aur` (el aviso aparece si suman más de 0), `Notifs.unread` y `Notifs.silenced`.

## Colores

Ningún archivo fuera de `theme/` lleva colores escritos: todos usan `Theme.primary`, `Theme.surface`, etc. Los valores por defecto son la paleta de `themes/palette.md`.

Si existe `~/.local/state/draqos/colors.json`, manda sobre ella. Está fuera de `~/.config` para que los colores generados no ensucien este repo. Claves, todas opcionales y en `#RRGGBB` o `#AARRGGBB`:

    background surface surfaceHigh outline
    text textStrong textMuted primary onPrimary
    red yellow green blue pink

Se recarga al cambiar el archivo, o con `qs -c draqos ipc call theme reload`.

## Fondos y colores (Super + W)

Necesita `matugen` (repositorio oficial) y enlazar su paquete:

    sudo pacman -S --needed matugen
    cd ~/draqos-dotfiles && stow -R quickshell matugen && stow --no-folding gtk

Las imágenes van en `~/Imágenes/Fondos` o en `wallpapers/` de este repo. Valen JPG, PNG y WebP (la miniatura de WebP necesita `qt6-imageformats`). En el selector: flechas y Enter, `C` cambia entre los colores del fondo y la paleta DraqOS, `R` pone uno al azar.

Todo lo hace `~/.local/bin/draqos-fondo`, que también sirve en una terminal del escritorio:

    draqos-fondo poner ~/Imágenes/Fondos/lago.jpg
    draqos-fondo colores no      # vuelve a la paleta DraqOS
    draqos-fondo estado

| Archivo de `~/.local/state/draqos/` | Lo lee |
| :--- | :--- |
| `fondo` (enlace a la imagen) | swaybg y hyprlock |
| `colors.json` | Quickshell (y `hyprland.lua` al iniciar, si se vuelven a poner bordes) |
| `kitty.conf` | kitty, al final de `kitty.conf` |
| `hyprlock.conf` | hyprlock |
| `fuzzel.ini` | fuzzel (`Super + R`) |
| `gtk.css` | Apps GTK 3 como Thunar, al abrirlas de nuevo (`thunar -q` para cerrarlo del todo). Necesita `stow --no-folding gtk` |

Las plantillas están en `matugen/.config/matugen/templates/`. matugen escribe en la subcarpeta `nuevo` y `draqos-fondo` solo pasa los archivos a su sitio si están completos.

Cada programa conserva en este repo sus colores de siempre y los generados van encima. Si faltan, todo funciona con la paleta DraqOS, también la pantalla de bloqueo. Para empezar de cero: `rm -r ~/.local/state/draqos/{colors.json,kitty.conf,hyprlock.conf,fondo}`.

### Fundidos y bordes

El fondo lo pinta `wallpapers/Wallpaper.qml` en una capa propia sobre swaybg y lo cambia con un fundido; los colores pasan de unos a otros en el mismo tiempo (`animSlow` en `theme/Theme.qml`). Con Waybar, o si Qt no puede abrir la imagen, se ve swaybg debajo.

Las ventanas, el dock, los paneles y el bloqueo no llevan borde. Para volver a ponerlo en las ventanas, en `hyprland.lua`: `border_size = 2` (y `rounding = 16` para las esquinas de antes). La ventana activa se distingue porque las demás se oscurecen (`dim_strength`). Para gastar menos batería, `enabled = false` en `blur`, que es lo que más consume.

## Si algo falla

`qs -c draqos log` muestra los mensajes. Para ver los errores en vivo: `qs -c draqos kill` y luego `qs -c draqos` en kitty.

## Qué está comprobado

Sin GPU, con Quickshell 0.3.2 sobre sway y con red, música, bandeja, batería, clima y audio simulados: barra, desplegables, menús, panel de sesión, colores desde `colors.json` y el cambio a Waybar y de vuelta. `hyprland.lua` pasa `Hyprland --verify-config` 0.57.2.

Con todas las partes juntas, del mismo modo: solo queda un panel abierto a la vez, los colores del fondo llegan a la barra, el dock y los paneles, `notify-send` sale en Quickshell, y `draqos-barra` cambia de Quickshell con sus avisos a Waybar con mako, y de vuelta.

Falta verlo en la laptop: cerrar un desplegable al pulsar fuera (usa una función propia de Hyprland), los espacios de trabajo reales, el wifi real, el brillo y varias pantallas.

Lanzador: probado del mismo modo, con teclado simulado y apps falsas: búsqueda en las cuatro categorías, abrir, copiar un emoji y rutas con espacios y símbolos. Falta en la laptop: el atajo real, abrir programas de verdad, la captura de una zona y la velocidad con tu carpeta personal.

Lienzo: probado en un Hyprland 0.57.2 aparte, con mouse y teclado simulados: arrastrar el fondo y las ventanas, la vista alejada, el dock, Alt + Tab, diálogos, cerrar ventanas, pulsaciones seguidas de Alt + Tab, ventanas lejanas y el cambio a mosaico y de vuelta. Faltan los gestos del panel táctil y varias pantallas.
