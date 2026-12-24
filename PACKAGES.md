# Daftar paket & ekstensi

Daftar deklaratif aplikasi, font, dan ekstensi GNOME yang dibutuhkan oleh
konfigurasi di repository ini. Repository **tidak** membundel binary aplikasi;
pasang dari sumber resmi OS tujuan sebelum menjalankan pemulihan konfigurasi.

Lihat juga [docs/dependencies.json](docs/dependencies.json) untuk snapshot versi
pada audit 2 Desember 2026 dan [docs/portability.md](docs/portability.md) untuk
catatan pindah PC.

## Paket Fedora (`dnf`)

```text
git
python3
python3-gobject
libX11
zsh
wezterm
tmux
oh-my-posh
nemo
nemo-python
zenity
peazip
micro
pgcli
```

> **Catatan versi WezTerm:** build aktif saat pemeriksaan 24 Desember 2026 adalah
> `wezterm 20261212_184726_520c8a7d` (baseline snapshot 2 Desember 2026 di
> `docs/dependencies.json` mencatat `wezterm 20261127_091011_1026152a`).

## Flatpak

| Application ID | Origin |
|---|---|
| `com.github.FeatherPad` | `fedora` |

## Homebrew

- `fzf`

## Font terminal

Font tidak dibundel di Git; cocokkan ketersediaannya dengan `fc-match` (arsip font
offline terpisah berada di artefak backup eksternal).

- `FiraCode Nerd Font`
- `Cascadia Mono`
- `MesloLGS NF`
- `JetBrains Mono`
- `Noto Color Emoji`

## Ekstensi GNOME aktif (29 UUID)

Sumber: [desktop/gnome/extensions.json](desktop/gnome/extensions.json). Pasang
versi yang kompatibel dengan versi GNOME pada PC tujuan; kode ekstensi tidak
dibundel di repository.

| UUID | Nama |
|---|---|
| `background-logo@fedorahosted.org` | Background Logo |
| `AlphabeticalAppGrid@stuarthayhurst` | Alphabetical App Grid |
| `boostvolume@shaquib.dev` | Boost Volume |
| `volume_scroller@francislavoie.github.io` | Volume Scroller |
| `volumePercentDisplay@pic16f887.github.com` | Volume Percent Display |
| `custom-hot-corners-extended@G-dH.github.com` | CHC-E (Custom Hot Corners - Extended) |
| `gnome-fuzzy-app-search@gnome-shell-extensions.Czarlie.gitlab.com` | GNOME Fuzzy App Search |
| `lockkeys@vaina.lt` | Lock Keys |
| `logomenu@aryan_k` | Logo Menu |
| `drive-menu@gnome-shell-extensions.gcampax.github.com` | Removable Drive Menu |
| `restartto@tiagoporsch.github.io` | Restart To |
| `rounded-window-corners@fxgn` | Rounded Window Corners Reborn |
| `BingWallpaper@ineffable-gmail.com` | Bing Wallpaper |
| `screenshort-cut@pauloimon` | Screenshort-cut |
| `SettingsCenter@lauinger-clan.de` | SettingsCenter |
| `show-desktop-button@amivaleo` | Show Desktop Button |
| `wifiqrcode@glerro.pm.me` | Wifi QR Code |
| `dash-to-dock@micxgx.gmail.com` | Dash to Dock |
| `gnome-ui-tune@itstime.tech` | Gnome 4x, 5x UI Improvements |
| `search-light@icedman.github.com` | Search Light |
| `just-perfection-desktop@just-perfection` | Just Perfection |
| `user-theme@gnome-shell-extensions.gcampax.github.com` | User Themes |
| `status-tray@keithvassallo.com` | Status Tray |
| `advanced-media-controller@sanjai.com` | Advanced Media Controller |
| `CoverflowAltTab@palatis.blogspot.com` | Coverflow Alt-Tab |
| `monitor@astraext.github.io` | Astra Monitor |
| `blur-my-shell@aunetx` | Blur my Shell |
| `gsconnect@andyholmes.github.io` | GSConnect |
| `user-theme-x@tuberry.github.io` | User Theme X |

## Tool modifikasi: Inshellisense

Inshellisense tidak dipasang langsung dari paket upstream mentah karena memuat
modifikasi tema, ikon, dan completion lokal. Lihat panduan build/aktivasi di
[terminal/inshellisense/README.md](terminal/inshellisense/README.md).
