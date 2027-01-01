# Zephyr — Glassmorphic Animated SDDM Theme

A premium, animated glassmorphic SDDM login theme that **auto-adapts** to whatever wallpaper you're using.

## Features

- **Animated gradient mesh** — three slow-drifting orbs create living atmosphere over your wallpaper
- **Frosted-glass login bar** — slides up when you select a user; translucent, elegant
- **Per-wallpaper palette** — reads colors from velvet's generated config every time you sync
- **Borderless, minimal** — no heavy chrome, just floating elements on your art
- **Smooth animations** — avatar selection glow, password focus glow, loading dots, error shake, success ripple

## Dynamic Wallpaper Integration

The theme stays in sync with velvet's color output (`~/.config/hypr/hyprlock-colors.conf`). Every time velvet regenerates colors for a new wallpaper:

1. Run `~/bin/sync-sddm-with-velvet.sh` to propagate colors to the theme
2. Restart SDDM greeter to see changes

### Optional: Auto-sync on wallpaper change

Add this to your Hyprland keybindings (in `hyprland.lua` or `.conf`) to auto-sync after any wallpaper command:

```lua
-- Instead of: hl.dsp.exec_cmd("velvet-wall next")
-- Use:
hl.dsp.exec_cmd("velvet-wall next && $HOME/bin/sync-sddm-with-velvet.sh")
```

Or whenever you set a custom wallpaper via Python/Pillow/etc., run:
```bash
~/bin/wallpaper-to-sddm.py /path/to/new-wallpaper.png
```

## Installation

### Step 1: Install to system location

```bash
# Copy theme to SDDM's theme directory (requires root)
sudo mkdir -p /usr/share/sddm/themes/zephyr/{components}
cp ~/.local/share/sddm/themes/zephyr/Main.qml /usr/share/sddm/themes/zephyr/
cp ~/.local/share/sddm/themes/zephyr/components/*.qml /usr/share/sddm/themes/zephyr/
cp ~/.local/share/sddm/themes/zephyr/theme.conf /usr/share/sddm/themes/zephyr/
cp ~/.local/share/sddm/themes/zephyr/metadata.desktop /usr/share/sddm/themes/zephyr/
```

### Step 2: Enable the theme

```bash
# Create/update sddm config for zephyr
cat > /etc/sddm.conf.d/zephyr.conf << 'EOF'
[Theme]
Current=zephyr
Dirs=/usr/share/sddm/themes
EOF

echo "[Zephyr] Theme configured! Restart sddm-greeter or reboot."
```

### Step 3: Make wallpaper accessible to SDDM

SDDM runs as the `sddm` user and needs read access to your wallpaper files. Either:

```bash
# Option A: Ensure home dir + pictures are world-readable
chmod o+r ~/Pictures/Wallpapers/*
# (already the case with 644 permissions — verified)

# Option B: Symlink to a world-accessible location
mkdir -p /var/lib/sddm/wallpapers
ln -sf ~/Pictures/Wallpapers/ember-dusk.png /var/lib/sddm/wallpapers/current.png
# Then update theme.conf: wallpaper=/var/lib/sddm/wallpapers/current.png
```

## Troubleshooting

### "Theme doesn't show wallpaper"
- Check file permissions: `ls -la ~/Pictures/Wallpapers/*`
- Ensure symlink works: `readlink -f ~/.local/state/velvet-wall-current`
- Test readability: `sudo -u sddm cat ~/.local/state/velvet-wall-current | head -c 100 > /dev/null`

### "Colors don't match my wallpaper"
- Run `~/bin/sync-sddm-with-velvet.sh` after changing wallpapers
- Verify velvet generated colors: `cat ~/.config/hypr/hyprlock-colors.conf`

### "Theme won't compile/load"
- QML syntax is validated by `qmllint` (should pass cleanly)
- Works with SDDM's Qt5 greeter (`sddm-greeter`); the wallpaper blur is done with a downscaled
  upscaled `Image`, so no QtQuick.Effects / QtGraphicalEffects package is needed
- If issues persist, check `/var/log/sddm/greeter.log`

## Files

```
zephyr/
├── Main.qml                 # Root composition (blurred BG + orbs + login panel)
├── theme.conf               # Palette + parameters (auto-synced from velvet)
├── metadata.desktop         # Theme identification for SDDM
└── components/
    ├── UserAvatar.qml       # Circular avatar with initials + hover state
    ├── LoginBar.qml         # Frosted glass password input bar
    └── IconButton.qml       # Minimal circular button for power controls
```

## Uninstall

```bash
sudo rm -rf /usr/share/sddm/themes/zephyr
sudo rm /etc/sddm.conf.d/zephyr.conf
# Or just edit Current= back to your previous theme name
```
