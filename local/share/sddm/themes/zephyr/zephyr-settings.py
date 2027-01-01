#!/usr/bin/env python3
"""Zephyr SDDM Settings — profile picture uploader + live theme tester.

GTK3 app (runs as your user):
  • Upload Image  — pick PNG/JPG/WebP/GIF/SVG/BMP; converts WebP (and other
                    formats Qt5 can't read) to PNG, keeps GIF animation.
  • Test Theme    — launches SDDM's own greeter in --test-mode, so you can see
                    the theme full-screen without logging out or rebooting.
  • Install Theme — installs the theme system-wide via polkit (pkexec).
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk, Pango  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

SRC = Path.home() / ".local" / "share" / "sddm" / "themes" / "zephyr"
PROFILE_DIR = SRC / "profile"
CONF = SRC / "theme.conf"
INSTALL_SCRIPT = SRC / "install.sh"

IMAGE_FILTERS = [
    "*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.bmp", "*.svg", "*.webp",
    "*.PNG", "*.JPG", "*.JPEG", "*.WEBP", "*.GIF", "*.BMP", "*.SVG",
]

CSS = b"""
window {
    background-color: #140c09;
}
.header-title {
    color: #f0dfd8;
    font-size: 21px;
    font-weight: 600;
}
.header-sub {
    color: #d7c2b9;
    font-size: 12px;
    opacity: 0.65;
}
.card {
    background-color: #271e19;
    border: 1px solid #52443d;
    border-radius: 18px;
}
.status {
    color: #d7c2b9;
    font-size: 12px;
}
.path-label {
    color: #a09085;
    font-size: 11px;
}
button {
    background-color: #322823;
    background-image: none;
    color: #f0dfd8;
    border: 1px solid #52443d;
    border-radius: 12px;
    padding: 10px 18px;
    box-shadow: none;
    text-shadow: none;
    -gtk-icon-shadow: none;
}
button:hover {
    background-color: #45362e;
    border-color: #ffb68f;
}
button:active {
    background-color: #ffb68f;
    color: #2b1408;
}
button.primary {
    background-image: none;
    background-color: #ffb68f;
    color: #2b1408;
    border: none;
    font-weight: 600;
}
button.primary:hover {
    background-color: #ffc7a8;
}
button.primary:active {
    background-color: #e39e78;
}
"""


def cover_square(img, size):
    img = img.convert("RGBA")
    w, h = img.size
    s = min(w, h)
    left = (w - s) // 2
    top = (h - s) // 2
    return img.crop((left, top, left + s, top + s)).resize((size, size), Image.LANCZOS)


def circle_frame(img, size=190):
    """Center-crop to square, mask into a circle, return RGBA PIL image."""
    img = img.convert("RGBA")
    w, h = img.size
    s = min(w, h)
    left = (w - s) // 2
    top = (h - s) // 2
    img = img.crop((left, top, left + s, top + s)).resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def write_conf_value(key, value):
    lines = []
    if CONF.exists():
        lines = CONF.read_text().splitlines()
    out = []
    found = False
    for line in lines:
        if line.strip().startswith(key + "="):
            if value is None:
                continue  # remove
            out.append(f"{key}={value}")
            found = True
        else:
            out.append(line)
    if not found and value is not None:
        # insert into [General]
        if "[General]" in out:
            out.insert(out.index("[General]") + 1, f"{key}={value}")
        else:
            out = ["[General]", f"{key}={value}"] + out
    CONF.write_text("\n".join(out) + "\n")


def read_conf_value(key):
    if not CONF.exists():
        return ""
    for line in CONF.read_text().splitlines():
        if line.strip().startswith(key + "="):
            return line.split("=", 1)[1].strip()
    return ""


def profile_abs(rel):
    if not rel:
        return None
    p = Path(rel)
    if not p.is_absolute():
        p = SRC / rel
    return p


class App(Gtk.Window):
    def __init__(self):
        super().__init__(title="Zephyr SDDM Settings")
        self.set_default_size(560, 620)
        self.set_border_width(26)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_icon_name("preferences-desktop-display")

        self._anim_source = None
        self._anim_frames = []
        self._anim_durations = []
        self._anim_idx = 0
        self._anim_tmpdir = None

        provider = Gtk.CssProvider()
        provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        self.add(box)

        title = Gtk.Label(label="Zephyr SDDM Theme", xalign=0)
        title.get_style_context().add_class("header-title")
        box.pack_start(title, False, False, 0)

        sub = Gtk.Label(label="Profile picture & theme preview", xalign=0)
        sub.get_style_context().add_class("header-sub")
        box.pack_start(sub, False, False, 0)

        # Preview card
        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        card.get_style_context().add_class("card")
        card.set_margin_top(6)
        box.pack_start(card, False, False, 0)

        self.preview = Gtk.Image()
        self.preview.set_size_request(190, 190)
        self.preview.set_margin_top(22)
        self.preview.set_halign(Gtk.Align.CENTER)
        card.pack_start(self.preview, False, False, 0)

        self.path_label = Gtk.Label(label="No profile picture selected", xalign=0.5)
        self.path_label.get_style_context().add_class("path-label")
        self.path_label.set_ellipsize(Pango.EllipsizeMode.MIDDLE)
        self.path_label.set_margin_bottom(18)
        self.path_label.set_margin_start(16)
        self.path_label.set_margin_end(16)
        self.path_label.set_max_width_chars(54)
        card.pack_start(self.path_label, False, False, 0)

        # Action buttons
        buttons = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.pack_start(buttons, False, False, 0)

        self.upload_btn = Gtk.Button(label="  Upload Image")
        self.upload_btn.set_image(Gtk.Image.new_from_icon_name("insert-image", Gtk.IconSize.BUTTON))
        self.upload_btn.set_always_show_image(True)
        self.upload_btn.connect("clicked", self.on_upload)
        buttons.pack_start(self.upload_btn, False, False, 0)

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        buttons.pack_start(row, False, False, 0)

        self.test_btn = Gtk.Button(label="  Test Theme")
        self.test_btn.set_image(Gtk.Image.new_from_icon_name("media-playback-start", Gtk.IconSize.BUTTON))
        self.test_btn.set_always_show_image(True)
        self.test_btn.connect("clicked", self.on_test)
        row.pack_start(self.test_btn, True, True, 0)

        self.install_btn = Gtk.Button(label="  Install Theme")
        self.install_btn.set_image(
            Gtk.Image.new_from_icon_name("emblem-ok-symbolic", Gtk.IconSize.BUTTON)
        )
        self.install_btn.set_always_show_image(True)
        self.install_btn.get_style_context().add_class("primary")
        self.install_btn.connect("clicked", self.on_install)
        row.pack_start(self.install_btn, True, True, 0)

        self.reset_btn = Gtk.Button(label="Reset to user icon")
        self.reset_btn.connect("clicked", self.on_reset)
        buttons.pack_start(self.reset_btn, False, False, 0)

        self.status = Gtk.Label(
            label="Supported: PNG, JPG, WebP, GIF (animated), BMP, SVG",
            xalign=0,
        )
        self.status.get_style_context().add_class("status")
        self.status.set_line_wrap(True)
        box.pack_start(self.status, False, False, 4)

        self.connect("destroy", self.on_destroy)
        self.load_current()

    # ---------- preview ----------
    def stop_animation(self):
        self._anim_source = None
        self._anim_frames = []
        self._anim_durations = []
        self._anim_idx = 0
        if self._anim_tmpdir:
            shutil.rmtree(self._anim_tmpdir, ignore_errors=True)
            self._anim_tmpdir = None

    def show_static(self, pil_img):
        self.stop_animation()
        frame = circle_frame(pil_img)
        tmpdir = tempfile.mkdtemp(prefix="zephyr-prev-")
        path = os.path.join(tmpdir, "preview.png")
        frame.save(path)
        self.preview.set_from_file(path)
        shutil.rmtree(tmpdir, ignore_errors=True)

    def show_animated(self, pil_img):
        self.stop_animation()
        self._anim_tmpdir = tempfile.mkdtemp(prefix="zephyr-prev-")
        self._anim_frames = []
        self._anim_durations = []
        n = getattr(pil_img, "n_frames", 1)
        for i in range(min(n, 80)):
            pil_img.seek(i)
            dur = pil_img.info.get("duration", 80) or 80
            frame = circle_frame(pil_img.copy())
            p = os.path.join(self._anim_tmpdir, f"f{i:03d}.png")
            frame.save(p)
            self._anim_frames.append(p)
            self._anim_durations.append(max(20, int(dur)))
        self._anim_idx = 0
        if self._anim_frames:
            self._anim_source = "playing"
            self.preview.set_from_file(self._anim_frames[0])
            GLib.timeout_add(max(20, self._anim_durations[0]), self._next_frame)

    def _next_frame(self):
        if self._anim_source != "playing" or not self._anim_frames:
            return False
        self._anim_idx = (self._anim_idx + 1) % len(self._anim_frames)
        self.preview.set_from_file(self._anim_frames[self._anim_idx])
        GLib.timeout_add(max(20, self._anim_durations[self._anim_idx]), self._next_frame)
        return False

    def load_current(self):
        rel = read_conf_value("profileImage")
        path = profile_abs(rel)
        if path and path.exists():
            self.path_label.set_text(str(path))
            try:
                img = Image.open(path)
                if path.suffix.lower() == ".gif" and getattr(img, "n_frames", 1) > 1:
                    self.show_animated(img)
                elif path.suffix.lower() == ".svg":
                    # render via GdkPixbuf
                    pb = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(path), 190, 190, True)
                    self.preview.set_from_pixbuf(pb)
                else:
                    self.show_static(img)
            except Exception as e:
                self.status.set_text(f"Could not preview image: {e}")
        else:
            self.preview.set_from_icon_name("avatar-default", Gtk.IconSize.DIALOG)
            self.path_label.set_text("Using each user's system avatar (no custom picture)")
            self.status.set_text("Supported: PNG, JPG, WebP, GIF (animated), BMP, SVG")

    # ---------- actions ----------
    def on_upload(self, _btn):
        dlg = Gtk.FileChooserDialog(
            title="Choose a profile picture",
            parent=self,
            action=Gtk.FileChooserAction.OPEN,
        )
        dlg.add_buttons(
            "Cancel", Gtk.ResponseType.CANCEL,
            "Open", Gtk.ResponseType.ACCEPT,
        )
        flt = Gtk.FileFilter()
        flt.set_name("Images (PNG, JPG, WebP, GIF, BMP, SVG)")
        for pat in IMAGE_FILTERS:
            flt.add_pattern(pat)
        dlg.add_filter(flt)
        all_flt = Gtk.FileFilter()
        all_flt.set_name("All files")
        all_flt.add_pattern("*")
        dlg.add_filter(all_flt)

        pics = Path.home() / "Pictures"
        if pics.exists():
            dlg.set_current_folder(str(pics))

        if dlg.run() == Gtk.ResponseType.ACCEPT:
            src = dlg.get_filename()
            dlg.destroy()
            if src:
                self.import_image(Path(src))
        else:
            dlg.destroy()

    def import_image(self, src):
        try:
            PROFILE_DIR.mkdir(parents=True, exist_ok=True)
            # clean old profile files
            for old in PROFILE_DIR.glob("profile.*"):
                old.unlink()

            ext = src.suffix.lower()
            if ext == ".svg":
                # SVGs are vector; Qt scales them itself. Store as-is.
                dest = PROFILE_DIR / "profile.svg"
                shutil.copyfile(src, dest)
                rel = "profile/profile.svg"
            else:
                im = Image.open(src)
                n = getattr(im, "n_frames", 1)
                if n > 1:
                    # Animated image (GIF / animated WebP) -> circular-masked GIF
                    dest = PROFILE_DIR / "profile.gif"
                    frames = []
                    for i in range(min(n, 120)):
                        im.seek(i)
                        frame = circle_frame(im.copy(), 256)
                        # binary alpha for GIF transparency
                        r, g, b, a = frame.split()
                        a = a.point(lambda v: 255 if v > 127 else 0)
                        frame = Image.merge("RGBA", (r, g, b, a))
                        frames.append(frame)
                    frames[0].save(
                        dest, save_all=True, append_images=frames[1:],
                        duration=im.info.get("duration", 80), loop=0,
                        disposal=2,
                    )
                    rel = "profile/profile.gif"
                else:
                    # Any still image (PNG/JPG/WebP/BMP/...) -> circular-masked PNG
                    dest = PROFILE_DIR / "profile.png"
                    circle_frame(im, 256).save(dest)
                    rel = "profile/profile.png"

            os.chmod(dest, 0o644)
            os.chmod(PROFILE_DIR, 0o755)
            write_conf_value("profileImage", rel)
            self.load_current()
            self.status.set_text(
                "Saved to the theme's profile folder. Click Test Theme to preview, "
                "then Install Theme to apply at the login screen."
            )
        except Exception as e:
            self.status.set_text(f"Failed to import image: {e}")

    def on_reset(self, _btn):
        write_conf_value("profileImage", None)
        for old in PROFILE_DIR.glob("profile.*"):
            old.unlink()
        self.load_current()
        self.status.set_text("Profile picture reset to each user's system avatar.")

    def on_test(self, _btn):
        if not (SRC / "Main.qml").exists():
            self.status.set_text("Theme source not found.")
            return
        env = os.environ.copy()
        env.setdefault("QT_QPA_PLATFORM", "xcb")
        # avoid clashing with the running session's Qt vars
        env.pop("QT_QPA_PLATFORMTHEME", None)
        try:
            subprocess.Popen(
                ["sddm-greeter", "--test-mode", "--theme", str(SRC)],
                env=env,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
            self.status.set_text(
                "Test preview opened. Tip: enter any password to preview the "
                "success animation and close it (nothing actually logs in)."
            )
        except Exception as e:
            self.status.set_text(f"Could not start test preview: {e}")

    def on_install(self, _btn):
        if not INSTALL_SCRIPT.exists():
            self.status.set_text("install.sh not found in the theme folder.")
            return
        self.status.set_text("Requesting administrator permission to install...")
        try:
            proc = subprocess.Popen(
                ["pkexec", "bash", str(INSTALL_SCRIPT)],
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
            )

            def poll():
                rc = proc.poll()
                if rc is None:
                    return True
                out = proc.stdout.read() if proc.stdout else ""
                if rc == 0:
                    self.status.set_text("Installed! Restart SDDM (or reboot) to see it at login.")
                else:
                    tail = out.strip().splitlines()[-1] if out.strip() else f"exit {rc}"
                    self.status.set_text(f"Install failed: {tail}")
                return False

            GLib.timeout_add(250, poll)
        except Exception as e:
            self.status.set_text(f"Could not run installer: {e}")

    def on_destroy(self, _w):
        self.stop_animation()
        Gtk.main_quit()


if __name__ == "__main__":
    app = App()
    app.show_all()
    Gtk.main()
