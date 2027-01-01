#!/usr/bin/env bash
# Velvet Desktop — Safe, conflict-free installer & uninstaller for Arch Linux
# Usage: ./install.sh [--dry-run] [--yes] [--no-packages] [--no-wallpapers] [--no-shell] [--with-sddm] [--uninstall]
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${HOME}/.local/state/velvet-dotfiles-backup"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="${BACKUP_ROOT}/${TIMESTAMP}"
MANIFEST="${BACKUP_DIR}/manifest.txt"

DRY_RUN=0
ASSUME_YES=0
INSTALL_PKGS=1
INSTALL_WALLS=1
INSTALL_SHELL=1
INSTALL_SDDM=0
UNINSTALL=0

for arg in "$@"; do
    case "$arg" in
        --dry-run)       DRY_RUN=1 ;;
        --yes|-y)        ASSUME_YES=1 ;;
        --no-packages)   INSTALL_PKGS=0 ;;
        --no-wallpapers) INSTALL_WALLS=0 ;;
        --no-shell)      INSTALL_SHELL=0 ;;
        --with-sddm)     INSTALL_SDDM=1 ;;
        --uninstall)     UNINSTALL=1 ;;
        -h|--help)
            cat <<'EOF'
Velvet Desktop dotfiles installer

Usage: ./install.sh [options]

Options:
  --dry-run        Preview every action without modifying files or packages
  -y, --yes        Run non-interactively (skip confirmation prompts)
  --no-packages    Skip pacman / AUR package installation
  --no-wallpapers  Skip copying bundled wallpapers to ~/Pictures/Wallpapers
  --no-shell       Skip installing .zshrc, .zshenv, .bashrc, .bash_profile
  --with-sddm      Also install the Zephyr SDDM theme (uses sudo)
  --uninstall      Restore the most recent backup from ~/.local/state/velvet-dotfiles-backup
  -h, --help       Show this help message
EOF
            exit 0
            ;;
        *)
            printf '\033[1;31m[error]\033[0m Unknown option: %s (try --help)\n' "$arg" >&2
            exit 1
            ;;
    esac
done

c_info() { printf '\033[1;34m[velvet]\033[0m %s\n' "$*"; }
c_ok()   { printf '\033[1;32m[ ok  ]\033[0m %s\n' "$*"; }
c_warn() { printf '\033[1;33m[warn ]\033[0m %s\n' "$*"; }
c_err()  { printf '\033[1;31m[error]\033[0m %s\n' "$*" >&2; }

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    c_err "Run this script as your normal user, not root."
    exit 1
fi

confirm() {
    local prompt="$1"
    [ "$ASSUME_YES" -eq 1 ] && return 0
    [ "$DRY_RUN" -eq 1 ] && return 0
    local reply
    read -r -p "$prompt [y/N] " reply
    [[ "$reply" =~ ^[Yy]([Ee][Ss])?$ ]]
}

# ---- Uninstall / Restore ----
if [ "$UNINSTALL" -eq 1 ]; then
    latest="$(find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | tail -n 1 || true)"
    if [ -z "$latest" ]; then
        c_err "No backup found in $BACKUP_ROOT"
        exit 1
    fi
    c_info "Restoring backup: $latest"
    if [ "$DRY_RUN" -eq 1 ]; then
        c_info "(dry-run) Would restore entries listed in $latest/manifest.txt"
        exit 0
    fi
    confirm "Restore files from $(basename "$latest")?" || { c_info "Cancelled."; exit 0; }
    if [ -f "$latest/manifest.txt" ]; then
        while IFS=$'\t' read -r action rel; do
            [ -z "$rel" ] && continue
            dst="${HOME}/${rel}"
            bak="${latest}/${rel}"
            if [ "$action" = "backed_up" ] && [ -e "$bak" ]; then
                rm -rf "$dst"
                mkdir -p "$(dirname "$dst")"
                cp -a "$bak" "$dst"
                c_ok "restored ~/$rel"
            elif [ "$action" = "created" ] && [ -e "$dst" ]; then
                rm -rf "$dst"
                c_ok "removed ~/$rel"
            fi
        done < "$latest/manifest.txt"
    fi
    c_ok "Restore complete. Reload Hyprland / Quickshell if running."
    exit 0
fi

# ---- Helpers ----
ensure_backup_dir() {
    if [ "$DRY_RUN" -eq 0 ] && [ ! -d "$BACKUP_DIR" ]; then
        mkdir -p "$BACKUP_DIR"
        : > "$MANIFEST"
    fi
}

backup_and_copy_file() {
    local src="$1"
    local rel="$2"
    local dst="${HOME}/${rel}"
    if [ "$DRY_RUN" -eq 1 ]; then
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            c_info "(dry-run) backup + update ~/$rel"
        else
            c_info "(dry-run) create ~/$rel"
        fi
        return 0
    fi
    ensure_backup_dir
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mkdir -p "$(dirname "${BACKUP_DIR}/${rel}")"
        cp -a "$dst" "${BACKUP_DIR}/${rel}"
        printf 'backed_up\t%s\n' "$rel" >> "$MANIFEST"
    else
        printf 'created\t%s\n' "$rel" >> "$MANIFEST"
    fi
    rm -rf "$dst"
    cp -a "$src" "$dst"
}

backup_and_copy_dir() {
    local src="$1"
    local rel="$2"
    local dst="${HOME}/${rel}"
    if [ "$DRY_RUN" -eq 1 ]; then
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            c_info "(dry-run) backup + replace dir ~/$rel"
        else
            c_info "(dry-run) create dir ~/$rel"
        fi
        return 0
    fi
    ensure_backup_dir
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mkdir -p "$(dirname "${BACKUP_DIR}/${rel}")"
        cp -a "$dst" "${BACKUP_DIR}/${rel}"
        printf 'backed_up\t%s\n' "$rel" >> "$MANIFEST"
    else
        printf 'created\t%s\n' "$rel" >> "$MANIFEST"
    fi
    rm -rf "$dst"
    cp -a "$src" "$dst"
}

patch_home_placeholder() {
    local rel="$1"
    local dst="${HOME}/${rel}"
    [ "$DRY_RUN" -eq 1 ] && return 0
    [ -f "$dst" ] || return 0
    python3 -c '
import pathlib, sys
p = pathlib.Path(sys.argv[1])
h = sys.argv[2]
p.write_text(p.read_text().replace("__HOME__", h))
' "$dst" "$HOME"
}

read_pkg_list() {
    local file="$1"
    grep -Ev '^\s*(#|$)' "$file" | tr '\n' ' '
}

c_info "Installing Velvet Desktop dotfiles from $REPO_DIR"
[ "$DRY_RUN" -eq 1 ] && c_warn "Dry-run mode — no files or packages will be modified."

# ---- 1. Packages ----
if [ "$INSTALL_PKGS" -eq 1 ]; then
    if command -v pacman >/dev/null 2>&1; then
        pacman_pkgs="$(read_pkg_list "$REPO_DIR/packages/pacman.txt")"
        if [ "$DRY_RUN" -eq 1 ]; then
            c_info "(dry-run) sudo pacman -S --needed $pacman_pkgs"
        elif confirm "Install required official Arch packages with pacman?"; then
            # shellcheck disable=SC2086
            sudo pacman -S --needed $pacman_pkgs
            c_ok "Official packages installed."
        else
            c_warn "Skipped pacman package installation."
        fi

        aur_pkgs="$(read_pkg_list "$REPO_DIR/packages/aur.txt")"
        aur_helper=""
        if command -v yay >/dev/null 2>&1; then aur_helper="yay"
        elif command -v paru >/dev/null 2>&1; then aur_helper="paru"
        fi
        if [ -n "$aur_helper" ]; then
            if [ "$DRY_RUN" -eq 1 ]; then
                c_info "(dry-run) $aur_helper -S --needed $aur_pkgs"
            elif confirm "Install optional AUR packages ($aur_pkgs) with $aur_helper?"; then
                # shellcheck disable=SC2086
                "$aur_helper" -S --needed $aur_pkgs || c_warn "Some AUR packages failed; continuing."
            fi
        else
            c_warn "No AUR helper (yay/paru) found. Install manually if desired: $aur_pkgs"
        fi
    else
        c_warn "pacman not found — skipping package installation (use --no-packages to silence)."
    fi
fi

# ---- 2. Config directories ----
c_info "Installing ~/.config directories..."
for d in hypr quickshell matugen kitty btop yazi tmux qt5ct qt6ct Kvantum xdg-desktop-portal Thunar xfce4 fzf; do
    [ -d "$REPO_DIR/config/$d" ] || continue
    backup_and_copy_dir "$REPO_DIR/config/$d" ".config/$d"
done

# Single config files (merge safely without wiping unrelated files in parent dirs)
for rel in \
    ".config/starship.toml" \
    ".config/brave-flags.conf" \
    ".config/gtk-3.0/settings.ini" \
    ".config/gtk-3.0/gtk.css" \
    ".config/gtk-4.0/settings.ini" \
    ".config/gtk-4.0/gtk.css" \
    ".config/mpv/mpv.conf" \
    ".config/mpv/input.conf"; do
    src="$REPO_DIR/config/${rel#.config/}"
    [ -f "$src" ] || continue
    backup_and_copy_file "$src" "$rel"
done

# bat theme
if [ -d "$REPO_DIR/config/bat/themes" ]; then
    for f in "$REPO_DIR/config/bat/themes/"*; do
        [ -f "$f" ] || continue
        backup_and_copy_file "$f" ".config/bat/themes/$(basename "$f")"
    done
fi

# App launcher NoDisplay overrides
if [ -d "$REPO_DIR/config/applications" ]; then
    for f in "$REPO_DIR/config/applications/"*.desktop; do
        [ -f "$f" ] || continue
        backup_and_copy_file "$f" ".local/share/applications/$(basename "$f")"
    done
fi

# ---- 3. Velvet helper scripts ----
c_info "Installing ~/.local/bin/velvet-* helpers..."
for f in "$REPO_DIR/local/bin/"velvet-*; do
    [ -f "$f" ] || continue
    name="$(basename "$f")"
    backup_and_copy_file "$f" ".local/bin/$name"
    [ "$DRY_RUN" -eq 0 ] && chmod +x "${HOME}/.local/bin/$name"
done

# ---- 4. SDDM Zephyr user theme files ----
if [ -d "$REPO_DIR/local/share/sddm/themes/zephyr" ]; then
    backup_and_copy_dir "$REPO_DIR/local/share/sddm/themes/zephyr" ".local/share/sddm/themes/zephyr"
fi

# ---- 5. Patch __HOME__ placeholders to current user's real $HOME ----
for rel in \
    ".config/qt5ct/qt5ct.conf" \
    ".config/qt6ct/qt6ct.conf" \
    ".config/matugen/templates/qt5ct.conf" \
    ".config/matugen/templates/qt6ct.conf" \
    ".local/share/sddm/themes/zephyr/theme.conf"; do
    patch_home_placeholder "$rel"
done

# ---- 6. Shell dotfiles ----
if [ "$INSTALL_SHELL" -eq 1 ]; then
    c_info "Installing shell configs..."
    for f in .zshrc .zshenv .bashrc .bash_profile; do
        [ -f "$REPO_DIR/shell/$f" ] || continue
        backup_and_copy_file "$REPO_DIR/shell/$f" "$f"
    done
fi

# ---- 7. Wallpapers (non-destructive: skips existing filenames) ----
if [ "$INSTALL_WALLS" -eq 1 ] && [ -d "$REPO_DIR/wallpapers" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
        c_info "(dry-run) copy bundled wallpapers to ~/Pictures/Wallpapers (skipping existing)"
    else
        mkdir -p "${HOME}/Pictures/Wallpapers" "${HOME}/Pictures/Screenshots"
        cp -rn "$REPO_DIR/wallpapers/." "${HOME}/Pictures/Wallpapers/"
        c_ok "Wallpapers copied to ~/Pictures/Wallpapers."
    fi
fi

# ---- 8. Ensure runtime directories & initial dynamic theme ----
if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "${HOME}/.local/state" "${HOME}/.cache/velvet-walls" "${HOME}/.local/share/velvet-brave/theme" "${HOME}/.local/share/velvet-brave/newtab" "${HOME}/.config/vivaldi/velvet-css"
    first_wall=""
    if [ -f "${HOME}/Pictures/Wallpapers/tiny-city.jpg" ]; then
        first_wall="${HOME}/Pictures/Wallpapers/tiny-city.jpg"
    else
        first_wall="$(find "${HOME}/Pictures/Wallpapers" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort | head -n 1 || true)"
    fi
    if [ -n "$first_wall" ] && command -v matugen >/dev/null 2>&1; then
        c_info "Generating initial dynamic theme from $(basename "$first_wall")..."
        if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ -x "${HOME}/.local/bin/velvet-wall" ]; then
            "${HOME}/.local/bin/velvet-wall" "$first_wall" || true
        else
            matugen image "$first_wall" --mode dark --type scheme-tonal-spot --quiet >/dev/null 2>&1 || true
            ln -sf "$first_wall" "${HOME}/.local/state/velvet-wall-current"
            printf '%s' "$first_wall" > "${HOME}/.local/state/velvet-wallpaper"
        fi
    fi

    if command -v bat >/dev/null 2>&1 && [ -f "${HOME}/.config/bat/themes/velvet.tmTheme" ]; then
        bat cache --build >/dev/null 2>&1 || true
    fi
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "${HOME}/.local/share/applications" >/dev/null 2>&1 || true
    fi
fi

# ---- 9. Optional system SDDM theme install ----
if [ "$INSTALL_SDDM" -eq 1 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
        c_info "(dry-run) sudo install Zephyr SDDM theme -> /usr/share/sddm/themes/zephyr"
    elif command -v sddm >/dev/null 2>&1; then
        c_info "Installing Zephyr SDDM theme (requires sudo)..."
        sudo mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d
        sudo rm -rf /usr/share/sddm/themes/zephyr
        sudo cp -r "${HOME}/.local/share/sddm/themes/zephyr" /usr/share/sddm/themes/zephyr
        if [ -f "$REPO_DIR/sddm/zephyr-theme.conf" ]; then
            sudo cp "$REPO_DIR/sddm/zephyr-theme.conf" /etc/sddm.conf.d/zephyr-theme.conf
        fi
        c_ok "SDDM theme installed. Enable SDDM with: sudo systemctl enable sddm"
    else
        c_warn "sddm not installed — skipping --with-sddm."
    fi
fi

# ---- 10. Friendly post-install summary ----
echo ""
if [ "$DRY_RUN" -eq 1 ]; then
    c_ok "Dry-run complete. Re-run without --dry-run to install."
else
    c_ok "Velvet Desktop installed successfully!"
    [ -d "$BACKUP_DIR" ] && c_info "Backup saved to: $BACKUP_DIR (revert with: ./install.sh --uninstall)"
    echo ""
    echo "Post-install checklist:"
    echo "  • Set monitor in ~/.config/hypr/hyprland.lua if your panel isn't eDP-1 (check: hyprctl monitors)"
    echo "  • Optional default shell: chsh -s /usr/bin/zsh"
    echo "  • Optional services: sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon"
    echo "  • Optional SDDM theme: re-run with --with-sddm"
    echo "  • Optional Vivaldi theming: enable 'Allow CSS modifications' in vivaldi://experiments and restart"
    echo "  • Start Hyprland (or run 'hyprctl reload' if already inside Hyprland)"
fi
