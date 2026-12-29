#!/usr/bin/env bash
# Alterna entre o tema escuro e o claro (SUPER + T)
# Uso: theme.sh [dark|light|toggle]
#   sem argumento: reaplica o tema salvo (ou o escuro)
#
# O Quickshell e o Hyprland leem o arquivo mode; o foot e os apps GTK abertos
# (Thunar) trocam de cores na hora

set -euo pipefail

readonly CONFIG_DIR="$HOME/.config"
readonly STATE="$CONFIG_DIR/colors/mode"
readonly SDDM_USER_CONF="/usr/share/sddm/themes/dotfiles/theme.conf.user"

current=$(cat "$STATE" 2>/dev/null || true)
[[ "$current" == "light" ]] || current=dark
case "${1:-$current}" in
    dark | light) mode="${1:-$current}" ;;
    toggle) [[ "$current" == "light" ]] && mode=dark || mode=light ;;
    *) echo "Uso: theme.sh [dark|light|toggle]" >&2; exit 1 ;;
esac

printf '%s\n' "$mode" > "$STATE"

# ─── Temas GTK ──────────────────────────────────────────────
# As regras ficam em gtk-3.0/gtk.css e gtk-4.0/gtk.css; as cores, em dois
# temas próprios que partem do Adwaita (Dotfiles-dark e Dotfiles-light). O
# GTK só lê o gtk.css quando um app abre, mas recarrega o tema quando o nome
# dele muda, e aí as regras pegam as cores novas nas janelas já abertas
readonly THEMES_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/themes"
for variant in dark light; do
    dir="$THEMES_DIR/Dotfiles-$variant"
    mkdir -p "$dir/gtk-3.0" "$dir/gtk-4.0"
    adwaita="gtk-contained.css"
    [[ "$variant" == "dark" ]] && adwaita="gtk-contained-dark.css"
    printf '/* Escrito por ~/.config/colors/theme.sh */\n@import url("resource:///org/gtk/libgtk/theme/Adwaita/%s");\n@import url("file://%s/colors/%s.css");\n' \
        "$adwaita" "$CONFIG_DIR" "$variant" > "$dir/gtk-3.0/gtk.css"
    printf '/* Escrito por ~/.config/colors/theme.sh */\n@import url("resource:///org/gtk/libgtk/theme/Default/Default-%s.css");\n@import url("file://%s/colors/%s.css");\n' \
        "$variant" "$CONFIG_DIR" "$variant" > "$dir/gtk-4.0/gtk.css"
done

# ─── foot: as cores que ele usa ao abrir ────────────────────
printf '# Escrito por ~/.config/colors/theme.sh\ninitial-color-theme=%s\n' \
    "$mode" > "$CONFIG_DIR/foot/theme.ini"

# ─── Tela de login: o instalador deixa este arquivo com o usuário ─
if [[ -w "$SDDM_USER_CONF" ]]; then
    printf '[General]\nmode=%s\n' "$mode" > "$SDDM_USER_CONF"
fi

# ─── Tema do sistema (GTK, apps do GNOME e ícones) ──────────
if [[ "$mode" == "light" ]]; then
    gtk_theme="Dotfiles-light" prefer_dark=0 scheme="prefer-light" icons="Papirus-Light"
else
    gtk_theme="Dotfiles-dark" prefer_dark=1 scheme="prefer-dark" icons="Papirus-Dark"
fi

# settings.ini vale para os apps via XWayland; no Wayland, o gsettings
if [[ -f "$CONFIG_DIR/gtk-3.0/settings.ini" ]]; then
    sed -i -e "s/^gtk-theme-name=.*/gtk-theme-name=$gtk_theme/" \
        -e "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=$prefer_dark/" \
        -e "s/^gtk-icon-theme-name=.*/gtk-icon-theme-name=$icons/" \
        "$CONFIG_DIR/gtk-3.0/settings.ini"
fi

if command -v gsettings &>/dev/null; then
    iface="org.gnome.desktop.interface"
    gsettings set "$iface" gtk-theme "$gtk_theme" &&
        gsettings set "$iface" color-scheme "$scheme" &&
        gsettings set "$iface" icon-theme "$icons" ||
        echo "Não foi possível aplicar o tema do sistema via gsettings." >&2
fi

# ─── Programas abertos ──────────────────────────────────────
# foot: SIGUSR1 passa para [colors-dark], SIGUSR2 para [colors-light]
if [[ "$mode" == "light" ]]; then
    pkill -USR2 -u "$(id -u)" -x foot || true
else
    pkill -USR1 -u "$(id -u)" -x foot || true
fi

# Hyprland relê o modo (cor de fundo); o portal GTK desenha a janela de
# salvar e só lê o gtk.css ao iniciar
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload >/dev/null || true
fi
systemctl --user try-restart xdg-desktop-portal-gtk.service 2>/dev/null || true
