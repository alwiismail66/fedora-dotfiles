"""Follow GNOME color preference inside Nemo without changing desktop settings."""
import gi

gi.require_version('Gtk', '3.0')
gi.require_version('Nemo', '3.0')
from gi.repository import Gio, GObject, Gtk, Nemo


class NemoFollowSystemTheme(GObject.GObject, Nemo.MenuProvider):
    """Keep GTK 3's dark-variant preference aligned with GNOME in this process."""
    def __init__(self):
        super().__init__()
        self._interface = Gio.Settings.new('org.gnome.desktop.interface')
        self._gtk = Gtk.Settings.get_default()
        if self._gtk is None:
            return
        self._interface.connect('changed::color-scheme', self._sync)
        self._interface.connect('changed::gtk-theme', self._sync)
        self._sync()

    def _sync(self, *_args):
        dark = self._interface.get_string('color-scheme') == 'prefer-dark'
        self._gtk.set_property('gtk-application-prefer-dark-theme', dark)
        print(f'Nemo theme sync: dark={dark}', flush=True)

    def get_file_items(self, *_args):
        return ()

    def get_background_items(self, *_args):
        return ()
