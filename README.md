# DraqOS dotfiles

Escritorio Hyprland sobre Arch Linux instalado a mano. Tema gris oscuro, wallpaper pixel art, barra Waybar central. Cada carpeta de configuración es un paquete de GNU Stow.

## Contenido

- hypr: hyprland.lua, hyprlock.conf y hypridle.conf
- quickshell: barra y paneles propios (guía en docs/escritorio-quickshell.md)
- waybar, kitty, fuzzel, mako, fastfetch: configuración de cada programa
- bash: prompt de dos colores y fastfetch al abrir kitty
- themes/palette.md: paleta (solo documentación, no se enlaza)
- wallpapers: fondo de escritorio, de login y de bloqueo
- system: copias de archivos de /etc (no se enlazan con Stow, se copian con sudo)

## Reinstalación (sobre un Arch ya instalado, usuario draq)

1. Paquetes oficiales (mesa y vulkan-radeon son para la GPU AMD de esta laptop):

        sudo pacman -S --needed hyprland hyprlock hypridle hyprpolkitagent hyprshutdown waybar kitty fuzzel mako fastfetch swaybg thunar firefox grim slurp wl-clipboard brightnessctl greetd stow git ttf-jetbrains-mono-nerd ttf-iosevka-nerd noto-fonts-emoji fd quickshell xdg-desktop-portal-hyprland xdg-desktop-portal-gtk pipewire pipewire-pulse pipewire-alsa wireplumber rtkit networkmanager mesa vulkan-radeon

2. hyprexpose (AUR; revisar el PKGBUILD antes de compilar):

        mkdir -p ~/aur && cd ~/aur && git clone https://aur.archlinux.org/hyprexpose-git.git
        cd hyprexpose-git && cat PKGBUILD && makepkg -sir

3. Dotfiles:

        git clone git@github.com:IDraq153/draqos-dotfiles.git ~/draqos-dotfiles
        cd ~/draqos-dotfiles && mkdir -p ~/.local/bin && stow hypr quickshell waybar kitty fuzzel mako fastfetch bash
        echo '[ -f ~/.config/draqos/bashrc ] && . ~/.config/draqos/bashrc' >> ~/.bashrc

   Si en el destino ya existe un archivo real, Stow se detiene sin borrar nada: muévelo y repite.

4. Sistema (revisar con diff antes de copiar, son archivos de esta laptop):

        sudo install -Dm644 wallpapers/ciudad-pixel.jpg /usr/share/backgrounds/draqos.jpg
        sudo cp system/etc/greetd/* /etc/greetd/
        sudo cp system/etc/default/grub /etc/default/grub
        sudo grub-mkconfig -o /boot/grub/grub.cfg
        sudo systemctl enable greetd

## Arranque y bloqueo

greetd abre start-hyprland al arrancar y al cerrar sesion, y hyprlock pide la contrasena. Rescate: Ctrl + Alt + F2, iniciar sesion y sudo systemctl disable greetd.

## Atajos propios (el resto esta en hyprland.lua)

- Super + Espacio: lanzador de apps, comandos, emojis y archivos
- Super + T: Firefox
- Super + O: captura de una zona, guardada en ~/Capturas y copiada al portapapeles
- Super + Tab: vista general de espacios de trabajo (hyprexpose)
- Super + L: bloquear
- Super + C: centro de control (con Quickshell)
- Super + N: notificaciones
- Super + Shift + flechas: mover la ventana
- Alt + Tab: siguiente ventana

## Recargar sin reiniciar

Hyprland y Quickshell recargan solos al guardar. Cambiar de barra: draqos-barra waybar o draqos-barra quickshell. Waybar: pkill -SIGUSR2 waybar. Mako: makoctl reload. Kitty: Ctrl + Shift + F5.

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
