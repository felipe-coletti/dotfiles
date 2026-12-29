#!/usr/bin/env bash
# install.sh — Instalação dos dotfiles Arch + Hyprland

set -euo pipefail

# ─── Cores ──────────────────────────────────────────────────
readonly RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m' NC='\033[0m'

# ─── Helpers ────────────────────────────────────────────────
log()     { printf "%b\n" "$1"; }
ok()      { log "${GREEN}✔${NC} $1"; }
warn()    { log "${YELLOW}⚠${NC} $1"; }
err()     { log "${RED}✖${NC} $1"; }
section() { log "\n${BLUE}── $1 ──${NC}"; }

# ─── Caminhos ───────────────────────────────────────────────
readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
readonly CONFIG_DIR="$HOME/.config"

readonly PKGS=(
    hyprland foot thunar libnotify
    playerctl brightnessctl wireplumber pipewire
    ttf-jetbrains-mono-nerd git rsync
    papirus-icon-theme noto-fonts-emoji
    noto-fonts noto-fonts-cjk
    qt5-wayland qt6-wayland dconf
    gtk3 xdg-user-dirs
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk hyprpolkitagent
    grim slurp wl-clip-persist bluez-utils
)

# ─── 1. Verificar pré-requisitos ─────────────────────────────
check_prereqs() {
    section "Verificando pré-requisitos"

    if [[ ! -f /etc/arch-release ]]; then
        warn "Este script foi feito para Arch Linux."
    fi

    if ! command -v git &>/dev/null; then
        err "git não encontrado."
        exit 1
    fi

    ok "Pré-requisitos verificados."
}

# ─── 2. Instalar pacotes ────────────────────────────────────
install_packages() {
    section "Instalando pacotes"

    local missing=()
    for pkg in "${PKGS[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            missing+=("$pkg")
        fi
    done

    if ((${#missing[@]})); then
        log "Pacotes faltando: ${missing[*]}"
        sudo pacman -S --needed --noconfirm "${missing[@]}"
        ok "Pacotes instalados."
    else
        ok "Todos os pacotes já estão instalados."
    fi

    install_quickshell
}

# A barra, os menus, as notificações e a tela de bloqueio são feitos no
# Quickshell, que fica no AUR: usa o pacman se ele já estiver nos
# repositórios oficiais, senão o yay ou o paru
install_quickshell() {
    if pacman -Qi quickshell &>/dev/null; then
        ok "Quickshell já está instalado."
    elif pacman -Si quickshell &>/dev/null; then
        sudo pacman -S --needed --noconfirm quickshell
        ok "Quickshell instalado."
    elif command -v yay &>/dev/null; then
        yay -S --needed --noconfirm quickshell
        ok "Quickshell instalado (AUR)."
    elif command -v paru &>/dev/null; then
        paru -S --needed --noconfirm quickshell
        ok "Quickshell instalado (AUR)."
    else
        warn "Quickshell não encontrado: instale pelo AUR (por exemplo, com o yay) para a barra, os menus e a tela de bloqueio funcionarem."
    fi
}

# ─── 3. Backup de configs existentes ────────────────────────
backup_existing() {
    section "Backup de configs existentes"

    local has_backup=false
    for dir in hypr quickshell foot colors gtk-3.0 gtk-4.0 xdg-desktop-portal; do
        local target="$CONFIG_DIR/$dir"
        if [[ -e "$target" ]]; then
            mkdir -p "$BACKUP_DIR"
            cp -r "$target" "$BACKUP_DIR/"
            has_backup=true
            warn "Backup: $target"
        fi
    done

    if $has_backup; then
        ok "Backup salvo em $BACKUP_DIR"
    else
        ok "Sem backups necessários."
    fi
}

# ─── 4. Copiar configurações ────────────────────────────────
copy_config() {
    section "Copiando configurações"

    mkdir -p "$CONFIG_DIR"

    for dir in hypr quickshell foot colors gtk-3.0 gtk-4.0 xdg-desktop-portal; do
        local src="$REPO_DIR/.config/$dir"
        local dst="$CONFIG_DIR/$dir"

        if [[ -d "$src" ]]; then
            # Sincroniza no lugar (sem apagar a pasta) para o autoreload do
            # Hyprland nunca encontrar a config ausente no meio da cópia.
            # Ficam de fora arquivos pessoais (favoritos do Thunar/GTK e o
            # tema claro/escuro escolhido, que post_install reaplica)
            rsync -a --delete \
                --exclude "/bookmarks" \
                --exclude "/mode" \
                "$src/" "$dst/"
            ok "Copiado: $dir"
        else
            warn "Pasta não encontrada: $src"
        fi
    done
}

# ─── 5. Pastas pessoais no idioma do sistema ────────────────
setup_user_dirs() {
    section "Pastas pessoais no idioma do sistema"

    if ! command -v xdg-user-dirs-update &>/dev/null; then
        warn "xdg-user-dirs não encontrado."
        return
    fi

    # Nomes padrão em inglês, usados quando a pasta ainda não está configurada
    local -A english=(
        [DESKTOP]=Desktop [DOWNLOAD]=Downloads [TEMPLATES]=Templates
        [PUBLICSHARE]=Public [DOCUMENTS]=Documents [MUSIC]=Music
        [PICTURES]=Pictures [VIDEOS]=Videos
    )

    # Nomes no idioma do sistema
    # (--dummy-output só gera a lista, sem criar nem mover nada)
    local localized
    localized=$(mktemp)
    xdg-user-dirs-update --force --dummy-output "$localized" >/dev/null

    local pattern='^XDG_([A-Z]+)_DIR="\$HOME/(.*)"$'
    local line key new old
    while IFS= read -r line; do
        [[ "$line" =~ $pattern ]] || continue
        key="${BASH_REMATCH[1]}"
        new="$HOME/${BASH_REMATCH[2]}"

        # Pasta atual: a configurada ou, sem configuração, a padrão em inglês
        old=$(xdg-user-dir "$key")
        if [[ "$old" == "$HOME" && -n "${english[$key]:-}" ]]; then
            old="$HOME/${english[$key]}"
        fi

        if [[ "$old" != "$new" && -d "$old" ]]; then
            if [[ -e "$new" ]]; then
                warn "Mantida: ${old#"$HOME/"} (${new#"$HOME/"} já existe)"
                xdg-user-dirs-update --set "$key" "$old"
                continue
            fi
            mv "$old" "$new"
            ok "Renomeada: ${old#"$HOME/"} → ${new#"$HOME/"}"
        fi

        mkdir -p "$new"
        xdg-user-dirs-update --set "$key" "$new"
    done < "$localized"

    rm -f "$localized"
    ok "Pastas pessoais configuradas."

    # Versões antigas criavam ~/Pictures/screenshots, que os atalhos nunca
    # usaram. Vazia, ela é apagada; com arquivos, vira a pasta de capturas
    # do idioma do sistema (a menos que essa já exista)
    local shots old
    shots=$("$REPO_DIR/.config/hypr/screenshot.sh" --folder)
    for old in "$(dirname "$shots")/screenshots" "$HOME/Pictures/screenshots"; do
        [[ -d "$old" && "$old" != "$shots" ]] || continue
        if rmdir "$old" 2>/dev/null; then
            ok "Removida a pasta vazia ${old#"$HOME/"}"
        elif [[ ! -e "$shots" ]]; then
            mv "$old" "$shots"
            ok "Renomeada: ${old#"$HOME/"} → ${shots#"$HOME/"}"
        fi
    done
}

# ─── 6. Wallpapers ──────────────────────────────────────────
# Vão para a pasta Wallpapers dentro da pasta de imagens do idioma do sistema
# (Imagens, Pictures…), onde o Quickshell os procura. Sem --delete, para não
# apagar os wallpapers que você adicionar lá
install_wallpapers() {
    section "Wallpapers"

    local pictures
    pictures=$(xdg-user-dir PICTURES 2>/dev/null || true)
    if [[ -z "$pictures" || "$pictures" == "$HOME" ]]; then
        pictures="$HOME/Pictures"
    fi

    mkdir -p "$pictures/Wallpapers"
    rsync -a "$REPO_DIR/wallpapers/" "$pictures/Wallpapers/"
    ok "Wallpapers copiados para ${pictures#"$HOME/"}/Wallpapers."
}

# ─── 7. Tema do SDDM ────────────────────────────────────────
install_sddm_theme() {
    section "Tema do SDDM"

    if ! command -v sddm &>/dev/null; then
        warn "SDDM não encontrado; tema não instalado."
        return
    fi

    local theme_dir=/usr/share/sddm/themes/dotfiles
    # theme.conf.user guarda o tema claro/escuro; fica com o usuário para
    # ~/.config/colors/theme.sh poder trocá-lo sem sudo
    sudo rsync -a --delete --exclude "/theme.conf.user" "$REPO_DIR/sddm/dotfiles/" "$theme_dir/"
    sudo touch "$theme_dir/theme.conf.user"
    sudo chown "$USER" "$theme_dir/theme.conf.user"
    sudo mkdir -p /etc/sddm.conf.d
    printf '[Theme]\nCurrent=dotfiles\n' | sudo tee /etc/sddm.conf.d/theme.conf >/dev/null

    ok "Tema do SDDM instalado e ativado."
}

# ─── 8. Ajustes finais ──────────────────────────────────────
post_install() {
    section "Ajustes finais"

    chmod +x "$REPO_DIR/install.sh"

    # Tema claro ou escuro: reaplica o escolhido (o escuro, na primeira vez)
    # na paleta, no foot, na tela de login e no tema GTK do sistema
    if "$CONFIG_DIR/colors/theme.sh"; then
        ok "Tema $(cat "$CONFIG_DIR/colors/mode") aplicado."
    else
        warn "Não foi possível aplicar o tema."
    fi

    # Fonte do GTK: no Wayland os apps leem o gsettings, não o settings.ini
    if command -v gsettings &>/dev/null; then
        gsettings set org.gnome.desktop.interface font-name "JetBrainsMono Nerd Font 10" ||
            warn "Não foi possível aplicar a fonte do GTK via gsettings."
    fi

    # Aplica a config na sessão atual, se o Hyprland estiver rodando
    if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        hyprctl reload >/dev/null
        # O mako, se ainda estiver rodando, ocupa o serviço de notificações
        pkill -x mako || true
        pkill -x quickshell || true
        setsid -f quickshell >/dev/null 2>&1
        # Os portais só leem a escolha da janela de arquivos e o tema (gtk.css)
        # ao iniciar. O portal GTK é quem desenha a janela de salvar
        systemctl --user try-restart xdg-desktop-portal-gtk.service xdg-desktop-portal.service 2>/dev/null || true
        ok "Hyprland, Quickshell e portal recarregados."
    fi

    ok "Instalação concluída."
}

# ─── 9. Resumo ──────────────────────────────────────────────
summary() {
    log "\n${GREEN}════════════════════════════════════${NC}"
    log "${GREEN}  Dotfiles instalados com sucesso!  ${NC}"
    log "${GREEN}════════════════════════════════════${NC}"
    log ""
    log "Para testar:"
    log "  ${BLUE}hyprctl reload${NC}"
    log "  ${BLUE}pkill -x quickshell; setsid -f quickshell${NC}"
    log ""
    log "Se algo deu errado, restaure o backup:"
    log "  ${BLUE}cp -r $BACKUP_DIR/* ~/.config/${NC}"
}

# ─── Main ───────────────────────────────────────────────────
main() {
    log "${BLUE}╔══════════════════════════════════════╗${NC}"
    log "${BLUE}║   Dotfiles Arch + Hyprland Installer ║${NC}"
    log "${BLUE}╚══════════════════════════════════════╝${NC}"

    check_prereqs
    install_packages
    backup_existing
    copy_config
    setup_user_dirs
    install_wallpapers
    install_sddm_theme
    post_install
    summary
}

main "$@"