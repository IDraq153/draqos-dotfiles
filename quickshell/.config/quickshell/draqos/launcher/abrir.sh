#!/bin/sh
# Abre un archivo o carpeta del lanzador con el programa que le toca.
#   abrir.sh RUTA
[ -e "$1" ] || exit 1
if [ -d "$1" ]; then
    command -v thunar >/dev/null && exec thunar "$1"
    exec gio open "$1"
fi
case "$1" in *.html|*.htm|*.svg) exec gio open "$1" ;; esac
case "$(file --brief --dereference --mime-type -- "$1")" in
    # Texto y codigo: al editor, dentro de kitty
    text/*|application/json|application/javascript|application/toml|application/x-*script|inode/x-empty)
        exec kitty "${VISUAL:-${EDITOR:-nvim}}" "$1" ;;
esac
exec gio open "$1"
