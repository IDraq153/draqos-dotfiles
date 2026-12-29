#!/bin/sh
# Tarjetas graficas y temperaturas, para services/SysInfo.qml.
#   sensores.sh tarjetas   una linea por GPU: ruta, controlador, nombre
#   sensores.sh leer       uso, memoria y temperatura de las GPU, y demas sensores
# La NVIDIA solo se mira en power/runtime_status, que no la despierta. No se usa
# lspci ni se leen sus sensores, porque eso si puede despertarla.
sys=${DRAQOS_SYS:-/sys}
ids=${DRAQOS_PCI_IDS:-/usr/share/hwdata/pci.ids}
tab=$(printf '\t')

leer() { cat "$1" 2>/dev/null; }

gpus() {
    for d in "$sys"/class/drm/card*; do
        case ${d##*/} in *-*) continue ;; esac      # card1-eDP-1 es una salida, no una GPU
        [ -e "$d/device/vendor" ] && echo "$d/device"
    done
}
driver() { basename "$(readlink "$1/driver")"; }

case "$1" in
tarjetas)
    for g in $(gpus); do
        v=$(leer "$g/vendor"); p=$(leer "$g/device")
        n=$(awk -v v="${v#0x}" -v p="${p#0x}" '
            /^[0-9a-f]/ { hay = ($1 == v) }
            hay && /^\t[0-9a-f]/ && $1 == p { sub(/^\t[0-9a-f]+ +/, ""); print; exit }' "$ids" 2>/dev/null)
        echo "$g$tab$(driver "$g")$tab$n"
    done
    ;;
leer)
    for g in $(gpus); do
        estado=$(leer "$g/power/runtime_status")
        uso=; usada=; total=
        if [ "$(driver "$g")" = amdgpu ] && [ "$estado" != suspended ]; then
            uso=$(leer "$g/gpu_busy_percent")
            usada=$(leer "$g/mem_info_vram_used")
            total=$(leer "$g/mem_info_vram_total")
            for h in "$g"/hwmon/hwmon*; do grados=$(leer "$h/temp1_input"); done
        else
            grados=
        fi
        echo "gpu$tab$g$tab$estado$tab$uso$tab$usada$tab$total$tab$grados"
    done
    for h in "$sys"/class/hwmon/hwmon*; do
        case $(leer "$h/name") in
            k10temp|zenpower|coretemp) n=Procesador ;;
            amdgpu) n=Gráfica ;;
            nvme) n=SSD ;;
            iwlwifi*|*phy*|ath*) n=Wi-Fi ;;
            spd5118|jc42) n=RAM ;;
            acpitz) n=Placa ;;
            *) continue ;;                          # incluye nouveau y nvidia
        esac
        t=$(leer "$h/temp1_input")
        [ -n "$t" ] && echo "temp$tab$n$tab$t"
    done
    ;;
*) sed -n '2,6p' "$0"; exit 2 ;;
esac
exit 0
