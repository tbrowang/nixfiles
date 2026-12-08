import subprocess
import gi

gi.require_version("Gtk", "4.0")
from gi.repository import Gtk, GLib

# ydotool click codes: 0xC0 left, 0xC1 right, 0xC2 middle
BUTTONS = [("Left", "0xC0"), ("Right", "0xC1"), ("Middle", "0xC2")]


class Win(Gtk.ApplicationWindow):
    def __init__(self, app):
        super().__init__(application=app, title="Autoclicker")
        self.set_default_size(300, -1)
        self.source = None
        self.count = 0

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        for m in ("top", "bottom", "start", "end"):
            getattr(box, f"set_margin_{m}")(16)
        self.set_child(box)

        self.interval = Gtk.SpinButton.new_with_range(10, 60000, 10)
        self.interval.set_value(100)
        self.button = Gtk.DropDown.new_from_strings([n for n, _ in BUTTONS])
        for label, w in (("Interval (ms)", self.interval), ("Button", self.button)):
            row = Gtk.Box(spacing=12)
            lab = Gtk.Label(label=label, xalign=0, hexpand=True)
            row.append(lab)
            row.append(w)
            box.append(row)

        self.toggle = Gtk.ToggleButton(label="Start")
        self.toggle.add_css_class("suggested-action")
        self.toggle.connect("toggled", self.on_toggle)
        box.append(self.toggle)

        self.status = Gtk.Label(label="Stopped")
        box.append(self.status)

    def tick(self):
        code = BUTTONS[self.button.get_selected()][1]
        subprocess.Popen(["ydotool", "click", code])
        self.count += 1
        self.status.set_text(f"Clicking… {self.count} clicks")
        return True

    def on_toggle(self, btn):
        if btn.get_active():
            self.count = 0
            btn.set_label("Stop")
            self.interval.set_sensitive(False)
            self.button.set_sensitive(False)
            self.source = GLib.timeout_add(int(self.interval.get_value()), self.tick)
        else:
            if self.source:
                GLib.source_remove(self.source)
                self.source = None
            btn.set_label("Start")
            self.interval.set_sensitive(True)
            self.button.set_sensitive(True)
            self.status.set_text(f"Stopped ({self.count} clicks)")


class App(Gtk.Application):
    def __init__(self):
        super().__init__(application_id="dev.nixfiles.Autoclicker")

    def do_activate(self):
        Win(self).present()


App().run()
