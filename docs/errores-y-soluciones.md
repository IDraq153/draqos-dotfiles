# DraqOS: errores y soluciones

- Sin red o SSH por el firewall: en la consola (Ctrl+Alt+F2), sudo nft destroy table inet draqos
- SSH esta deshabilitado en el arranque: sudo systemctl start sshd
- MasonUpdate no existe en nvim: :Lazy load mason.nvim y luego :MasonUpdate
- Pegado a medias: envolver el bloque entre llaves { }
- MobaXterm muestra [200~ al pegar: ejecutar reset
- du da "Permiso denegado" en el almacenamiento de Podman: es normal
- Autocompletado de subcomandos en bash: instalar bash-completion
- lynis: no interrumpir; indice 67 sin advertencias (2026-12-07)

## Riesgos aceptados
- Sin respaldo de /home
- Restauracion de snapshot no ensayada
- Si hyprlock falla, el escritorio queda abierto
