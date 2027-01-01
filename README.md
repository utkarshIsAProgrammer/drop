# drop

Clean, self-contained **Arch Linux + Hyprland (Lua 0.57+) + Quickshell + Matugen** dotfiles featuring a borderless liquid-glass top pill, unified dynamic wallpaper theming across apps, and zero hardcoded usernames or personal data.

## Quick Install

```bash
git clone git@github.com:utkarshIsAProgrammer/drop.git ~/drop
cd ~/drop
./install.sh --dry-run   # preview every change safely
./install.sh             # install with automatic backups
```

## Installer Options

| Flag | Description |
| --- | --- |
| `--dry-run` | Preview actions without changing files or installing packages |
| `-y, --yes` | Run non-interactively |
| `--no-packages` | Skip `pacman` / AUR package installation |
| `--no-wallpapers` | Skip copying bundled wallpapers to `~/Pictures/Wallpapers` |
| `--no-shell` | Skip `.zshrc`, `.zshenv`, `.bashrc`, `.bash_profile` |
| `--with-sddm` | Also install the Zephyr SDDM login theme (uses `sudo`) |
| `--uninstall` | Restore the latest backup and remove newly created files |

## What's Included

- **`config/hypr/`** — Hyprland (Lua config), Hypridle, Hyprlock, nightlight shader, Matugen colors
- **`config/quickshell/`** — Velvet liquid-glass pill, launcher, control center, clipboard, emojis, notifications, wallpapers, keybinds, settings, power menu
- **`config/matugen/`** — Dynamic Material You templates for Quickshell, Hyprland, Hyprlock, Kitty, Yazi, GTK 3/4, Qt 5/6, Starship, btop, bat, fzf, tmux, Brave, Vivaldi, and mpv
- **`config/kitty/`, `btop/`, `yazi/`, `tmux/`, `bat/`, `fzf/`, `mpv/`, `starship.toml`, `brave-flags.conf`**
- **`config/gtk-3.0/`, `gtk-4.0/`, `qt5ct/`, `qt6ct/`, `Kvantum/`, `Thunar/`, `xfce4/`, `xdg-desktop-portal/`**
- **`config/applications/`** — `NoDisplay=true` overrides hiding `xarchiver`, `yazi`, and `mpv` from the app launcher (keeps file associations working)
- **`local/bin/velvet-*`** — wallpaper switcher, screenshot tool, gamemode, pin, sysmon, avatar picker, SDDM avatar sync, power sync, doctor
- **`local/share/sddm/themes/zephyr/`** — matching SDDM login theme (clean, no personal avatar)
- **`shell/`** — `.zshrc`, `.zshenv`, `.bashrc`, `.bash_profile` (with permanent `history -c` support)
- **`packages/`** — curated `pacman.txt`, `aur.txt`, and `optional.txt`
- **`wallpapers/`** — 19 starter wallpapers (15 MB)

## How Conflicts Are Avoided

1. Every existing file or directory is backed up to `~/.local/state/velvet-dotfiles-backup/<timestamp>/` before replacement.
2. Files are **copied** (not symlinked) so Matugen and in-pill Settings edits never break git state or pull updates.
3. Hardcoded home paths (`qt5ct`, `qt6ct`, SDDM) use `__HOME__` placeholders patched to the installing user's real `$HOME`.
4. Wallpapers are copied with `cp -rn` (existing files are never overwritten).
5. Run `./install.sh --uninstall` at any time to roll back to your previous setup.

## Key Shortcuts

| Keybind | Action |
| --- | --- |
| `Super + Space` | App launcher pill |
| `Super + ,` | Pill settings |
| `Super + Tab` | Window switcher |
| `Super + A` | Control center |
| `Super + Shift + V` | Clipboard history |
| `Super + .` | Emoji picker |
| `Super + N` | Notifications |
| `Super + D` | Calendar & stats |
| `Super + W` | Wallpaper picker |
| `Super + Shift + W` | Next wallpaper + recolor |
| `Super + K` | Shortcuts guide |
| `Super + X` | Power menu |
| `Super + Return` | Kitty terminal |
| `Super + E` | Yazi file manager |
| `Super + Shift + E` | Thunar |
| `Super + B` | Brave browser |
| `Super + M` | System monitor (`btop`) |
| `Super + L` | Lock screen |
| `Print` / `Shift + Print` | Region / full screenshot |

## Notes After Installing

- **Monitor:** `~/.config/hypr/hyprland.lua` defaults `eDP-1` to `1920x1080@60`. Check `hyprctl monitors` and update if your display name differs.
- **Services:** Enable what you need: `sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon`
- **Shell:** Switch to zsh with `chsh -s /usr/bin/zsh`
- **Vivaldi:** Dynamic UI CSS is written to `~/.config/vivaldi/velvet-css/velvet.css`. Enable **Allow CSS modifications** in `vivaldi://experiments` and restart Vivaldi.
- **Optional fonts & apps:** See [packages/optional.txt](packages/optional.txt).
