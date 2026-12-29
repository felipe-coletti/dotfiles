#!/usr/bin/env bash
# Tira uma captura de tela e a salva na pasta de capturas, dentro da pasta de
# imagens, as duas com o nome no idioma do sistema (Imagens/Capturas de tela,
# Pictures/Screenshots…)
# Uso: screenshot.sh [area]   (sem argumento: a tela inteira)
#      screenshot.sh --folder (só mostra o caminho da pasta, usado pelo instalador)

set -euo pipefail

# Nome da pasta de capturas, como no GNOME e no KDE
lang="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
case "${lang%%.*}" in
    pt_PT*) name="Capturas de ecrã" ;;
    pt*)    name="Capturas de tela" ;;
    es*)    name="Capturas de pantalla" ;;
    fr*)    name="Captures d’écran" ;;
    de*)    name="Bildschirmfotos" ;;
    ru*)    name="Снимки экрана" ;;
    zh*)    name="截图" ;;
    id*)    name="Tangkapan layar" ;;
    ar*)    name="لقطات الشاشة" ;;
    hi*)    name="स्क्रीनशॉट" ;;
    bn*)    name="স্ক্রিনশট" ;;
    *)      name="Screenshots" ;;
esac

pictures=$(xdg-user-dir PICTURES 2>/dev/null || true)
if [[ -z "$pictures" || "$pictures" == "$HOME" ]]; then
    pictures="$HOME/Pictures"
fi

dir="$pictures/$name"
if [[ "${1:-}" == "--folder" ]]; then
    echo "$dir"
    exit 0
fi
mkdir -p "$dir"
file="$dir/screenshot-$(date +%Y%m%d-%H%M%S).png"

if [[ "${1:-}" == "area" ]]; then
    region=$(slurp) || exit 0   # Esc cancela a seleção
    grim -g "$region" "$file"
else
    grim "$file"
fi
