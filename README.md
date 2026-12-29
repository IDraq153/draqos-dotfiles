# DraqOS dotfiles

Escritorio Hyprland sobre Arch Linux instalado a mano: barra, dock, lanzador y paneles propios hechos con Quickshell, al estilo de Monolith, con los colores sacados del fondo de pantalla. Cada carpeta de configuración es un paquete de GNU Stow: los archivos viven aquí y `~/.config` solo tiene enlaces.

## Qué hace cada parte

### El escritorio (paquete `quickshell`)

| Parte | Qué es | Se abre con |
| :--- | :--- | :--- |
| Barra | Isla arriba: reloj, clima, espacios, música, bandeja, CPU y RAM, avisos, red, volumen, batería y apagado | Siempre visible |
| Dock | Apps fijadas y abiertas | Siempre visible |
| Lanzador | Busca apps, comandos, emojis y archivos | Super + Espacio |
| Centro de control | Wi-Fi, Bluetooth, no molestar, volumen, brillo, música y monitor | Super + C |
| Notificaciones | Avisos arriba a la derecha y la lista de los pendientes | Super + N |
| Fondos | Elige el fondo y saca de él los colores | Super + W |
| Mi equipo | Sistema, actualizaciones de pacman y AUR, noticias de Arch y limpieza | Super + I |

Mi equipo nunca actualiza solo: "Actualizar" abre kitty para que veas el proceso y escribas tu contraseña.

También trae tres órdenes en `~/.local/bin`: `draqos-barra` (cambia entre Quickshell y Waybar), `draqos-fondo` (fondo y colores) y `draqos-mantenimiento` (actualizar y limpiar).

Los ajustes diarios (dock, clima, módulos de la barra) están en `quickshell/.config/quickshell/draqos/config.json`. La guía completa es [docs/escritorio-quickshell.md](docs/escritorio-quickshell.md).

### Los demás paquetes de Stow

| Paquete | Qué configura |
| :--- | :--- |
| `hypr` | Hyprland (`hyprland.lua`: ventanas, atajos y arranque; `lienzo.lua`: las ventanas sueltas), bloqueo (`hyprlock.conf`) e inactividad (`hypridle.conf`: bloquea a los 10 minutos) |
| `matugen` | Plantillas que convierten el fondo en colores para Quickshell, kitty, hyprlock, fuzzel y GTK |
| `gtk` | Lleva esos colores a Thunar y demás apps GTK 3 (`stow --no-folding gtk`) |
| `kitty` | Terminal translúcida |
| `fastfetch` | Datos del sistema con el gato y la luna |
| `bash` | Prompt de dos colores y fastfetch al abrir kitty |
| `nvim` | Neovim (atajos al final) |
| `waybar`, `mako` | Barra y notificaciones de respaldo |
| `fuzzel` | Lanzador sencillo (Super + R) y respaldo del nuevo |

### Lo que no se enlaza

| Carpeta | Contenido |
| :--- | :--- |
| `wallpapers/` | Fondo de escritorio, de login y de bloqueo |
| `themes/palette.md` | La paleta DraqOS, la que se usa cuando no hay colores del fondo |
| `system/etc/` | Copias de `/etc`: greetd (login), grub, cortafuegos (nftables), auditoría (audit) y bloqueo de protocolos (modprobe.d). Se copian con sudo |
| `system/pkglist*.txt` | Paquetes instalados, oficiales y del AUR |
| `containers/` | Contenedor de Volatility |
| `docs/` | Guía del escritorio y [errores y soluciones](docs/errores-y-soluciones.md) |

Los colores generados, el fondo elegido y el historial del lanzador se guardan en `~/.local/state/draqos/`, fuera de este repo.

## Reinstalación (sobre un Arch ya instalado, usuario draq)

1. Paquetes oficiales (mesa y vulkan-radeon son para la GPU AMD de esta laptop):

        sudo pacman -S --needed hyprland hyprlock hypridle hyprpolkitagent hyprshutdown waybar kitty fuzzel mako fastfetch swaybg thunar firefox grim slurp wl-clipboard brightnessctl greetd stow git ttf-jetbrains-mono-nerd ttf-iosevka-nerd noto-fonts-emoji fd quickshell matugen pacman-contrib hwdata playerctl bluez bluez-utils xdg-desktop-portal-hyprland xdg-desktop-portal-gtk pipewire pipewire-pulse pipewire-alsa wireplumber rtkit networkmanager mesa vulkan-radeon

2. hyprexpose (AUR; revisar el PKGBUILD antes de compilar):

        mkdir -p ~/aur && cd ~/aur && git clone https://aur.archlinux.org/hyprexpose-git.git
        cd hyprexpose-git && cat PKGBUILD && makepkg -sir

3. Dotfiles:

        git clone https://github.com/IDraq153/draqos-dotfiles.git ~/draqos-dotfiles
        cd ~/draqos-dotfiles && mkdir -p ~/.local/bin && stow hypr quickshell matugen waybar kitty fuzzel mako fastfetch bash && stow --no-folding gtk
        echo '[ -f ~/.config/draqos/bashrc ] && . ~/.config/draqos/bashrc' >> ~/.bashrc

   Si en el destino ya existe un archivo real, Stow se detiene sin borrar nada: muévelo y repite.

4. Sistema (revisar con diff antes de copiar, son archivos de esta laptop):

        sudo install -Dm644 wallpapers/ciudad-pixel.jpg /usr/share/backgrounds/draqos.jpg
        sudo cp system/etc/greetd/* /etc/greetd/
        sudo cp system/etc/default/grub /etc/default/grub
        sudo grub-mkconfig -o /boot/grub/grub.cfg
        sudo systemctl enable greetd

5. Cerrar sesión y volver a entrar. Barra, dock, fondo y lienzo arrancan solos, con el fondo de `wallpapers/`. Los tuyos van en `~/Imágenes/Fondos` y se eligen con Super + W.

## Arranque y bloqueo

greetd abre start-hyprland al arrancar y al cerrar sesion, y hyprlock pide la contrasena. Rescate: Ctrl + Alt + F2, iniciar sesion y sudo systemctl disable greetd.

## Atajos propios (el resto esta en hyprland.lua)

- Super + Espacio: lanzador de apps, comandos, emojis y archivos
- Super + R: fuzzel
- Super + Q: kitty
- Super + X: cerrar la ventana
- Super + T: Firefox
- Super + O: captura de una zona, guardada en ~/Capturas y copiada al portapapeles
- Super + F: maximizar la ventana y volver
- Super + L: bloquear
- Super + C: centro de control
- Super + N: notificaciones
- Super + W: fondos y colores
- Super + I: Mi equipo
- Alt + Tab: siguiente ventana
- Super + G: cambiar entre el lienzo y el mosaico

### El lienzo

Las ventanas quedan sueltas en un espacio sin bordes, uno por cada espacio de trabajo, y la vista se mueve por él.

| Con el mouse | |
| :--- | :--- |
| Arrastrar el fondo | Mover la vista (con Super también) |
| Super + rueda apretada | Mover la vista, también encima de una ventana |
| Tres dedos en el panel táctil | Mover la vista |
| Cuatro dedos a los lados | Cambiar de espacio de trabajo |
| Super + arrastrar una ventana | Moverla. Con el botón derecho, cambiar su tamaño |
| Rueda hacia abajo en el fondo, o Super + rueda | Alejarse para ver todo |

| Con el teclado | |
| :--- | :--- |
| Super + Tab | Alejarse para ver todo |
| Alt + Tab, Alt + Shift + Tab | Viajar a la ventana siguiente o a la anterior |
| Super + flechas | Ir a la ventana de ese lado |
| Super + Shift + flechas | Mover la ventana |
| Super + Z | Juntar las ventanas alrededor de la enfocada |
| Super + V | Fijar la ventana a la pantalla: no se mueve con la vista |

Elegir una ventana en el dock, con Alt + Tab o con la vista alejada viaja por el lienzo hasta ella, como una cámara, y la maximiza; al alejarse, elegir otra o pulsar Super + F recupera su tamaño y su sitio. Un clic normal dentro de una ventana no la maximiza. Con la vista alejada: clic para ir, arrastrar para mover ventanas, rueda para acercarse, O para ordenar y Escape para volver.

En el mosaico (Super + G) vuelven las columnas de antes: Super + Tab es hyprexpose, Super + rueda y tres dedos cambian de espacio y Super + V suelta una ventana. El modo se recuerda en `~/.local/state/draqos/ventanas`.

## Volver atrás

Solo a la barra de antes, en una terminal del escritorio (no por SSH):

    draqos-barra waybar          # vuelve Waybar, con mako y fuzzel
    draqos-barra quickshell      # vuelve el escritorio nuevo

Si `draqos-barra` no se encuentra, usa `~/.local/bin/draqos-barra`. El cambio se recuerda, y si Quickshell no arranca al iniciar sesión, Waybar entra sola.

Del lienzo a las columnas de antes: Super + G, y otra vez para volver.

El escritorio completo de antes (sin Quickshell ni lienzo) es el commit `3a893eb`:

    draqos-barra waybar
    cd ~/draqos-dotfiles && stow -D hypr quickshell matugen gtk
    git switch --detach 3a893eb && stow hypr      # y cerrar sesión

Para regresar: `stow -D hypr && git switch main && stow hypr quickshell matugen && stow --no-folding gtk`.

Si el escritorio no responde: Ctrl + Alt + F2, iniciar sesión y

    mkdir -p ~/.local/state/draqos && echo waybar > ~/.local/state/draqos/barra

Los demás errores conocidos están en [docs/errores-y-soluciones.md](docs/errores-y-soluciones.md).

## Recargar sin reiniciar

Hyprland y Quickshell recargan solos al guardar. Waybar: pkill -SIGUSR2 waybar. Mako: makoctl reload. Kitty: Ctrl + Shift + F5.

## Neovim (paquete nvim)

Requiere: neovim ripgrep fd tree-sitter-cli unzip nodejs npm python base-devel wl-clipboard.
Instalar: `stow nvim` y abrir `nvim`.

| Atajo | Acción |
| :--- | :--- |
| Ctrl + B | Explorador |
| Ctrl + P | Buscar archivo |
| Espacio f g | Buscar texto |
| Ctrl + S | Guardar |
| Ctrl + / | Comentar |
| Ctrl + ñ, Espacio t | Terminal |
| Shift + H / L | Cambiar de pestaña |
| Espacio x | Cerrar pestaña |
| F12 / F2 | Definición / renombrar |
| Espacio ? | Ver atajos |
| Ctrl + F | Buscar en el archivo |
| F1 | Paleta de comandos |
| Ctrl + Q | Salir |
| Ctrl + X / Ctrl + V | Cortar / pegar |
