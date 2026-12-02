FeatherPad Flatpak follows GNOME light/dark mode at the next app launch.
A user service writes only private FeatherPad kdeglobals palette and text/darkColorScheme.
The app is never force-closed; while it runs, changes wait until all FeatherPad instances close.
Qt style is Breeze from the existing Fedora Qt6 runtime. Other apps and global desktop settings are unchanged.
No extra packages or broad Flatpak permissions were added.
Palette files retain upstream LGPL license headers.
Rollback: close FeatherPad, stop/disable featherpad-theme-sync.service, restore fp.conf from the snapshot, and restore the previous per-app Flatpak override (or remove it if absent before). Remove private kdeglobals if it was absent before.
Snapshot: /home/alwi/.backup/fedora/featherpad-theme-sync/20261127-182838

W3C palette update
Source: /home/alwi/alwi/W3C Design Tokens.txt
Custom palettes: palettes/W3CDesignDark.colors and W3CDesignLight.colors.
Custom syntax: syntax/fp_dark_syntax_colors.conf and fp_light_syntax_colors.conf.
Mapping and contrast results: palette-map.json.
The service maintains these colors; edit the templates to customize them, or disable the service before manual color customization in FeatherPad.
Editor background remains FeatherPad grayscale; Qt surfaces use Storm Gray.
Backup before this update: /home/alwi/.backup/fedora/featherpad-w3c-palette/20261127-184507

Editor revision: dark background #181818, light background #f2f2f2. Syntax colors follow WezTerm custom1 with minimal contrast adjustments; see wezterm-syntax-map.json. W3C interface colors retained. Applies after all FeatherPad windows close.
Pre-change snapshot: /home/alwi/.backup/fedora/featherpad-wezterm-syntax/20261127-185131
