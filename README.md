# Fedora setup

**Mulai di sini** — pilih tindakan, lalu buka panduan singkat di root repository.

- **Mengambil perubahan konfigurasi ke Git:** [CAPTURE.md](CAPTURE.md)
- **Memulihkan konfigurasi:** [RESTORE.md](RESTORE.md)
- **Daftar paket, font & ekstensi GNOME:** [PACKAGES.md](PACKAGES.md)
- **Ringkasan dan isi repository:** README ini
- Audit, dependensi, portability, dan bukti tes: [docs/](docs/)

Konfigurasi terpilih dari laptop aktif Alwi, diaudit 2 Desember 2026. Repository ini
memisahkan sumber yang dipelihara dari arsip backup dan tidak menyalin seluruh
`.backup/fedora`. Tidak ada instalasi ulang konfigurasi ke laptop selama pembuatannya.

- [Hasil audit dan batas bukti](docs/audit.md)
- [Dependensi dan versi](docs/dependencies.json)
- [Pindah PC / penyesuaian HOME](docs/portability.md)
- [Pemulihan dan rollback](docs/restore.md)
- [Shortcut terminal](docs/shortcuts/report.html) — inventaris pengujian sebelumnya, bukan audit fisik baru.
- [Inshellisense modifikasi](terminal/inshellisense/README.md)

## Perintah yang paling sering dipakai

Jalankan dari folder repository:

```sh
# Pratinjau dulu
python3 scripts/capture.py oh-my-posh

# Setelah hasilnya cocok, salin ke repository
python3 scripts/capture.py oh-my-posh --apply

# Tinjau lalu commit sendiri
git diff
git add .
git commit -m "Update prompt configuration"
```

Ganti `oh-my-posh` dengan `wezterm`, `zsh`, `tmux`, `micro`, `pgcli`, `nemo`,
`featherpad`, atau `inshellisense-theme`. `capture` belum menjadi perintah shell
pendek; jalankan lewat `python3 scripts/capture.py` seperti contoh.

## Struktur

`terminal/`: WezTerm, Oh My Posh, Zsh, tmux, Inshellisense.
`apps/`: Nemo/PeaZip, Micro, pgcli, FeatherPad, preferensi Git tanpa identitas.
`desktop/gnome/`: daftar 29 ekstensi ACTIVE dan pengaturan yang berhasil dibaca.
`scripts/`: preview/pemulihan file, preview/pemulihan settings, pembangunan kandidat.
`docs/`: bukti, keterbatasan, dependensi, shortcut.

Skrip **tidak** memasang paket OS, mengaktifkan service/ekstensi, mengganti tema
sistem, atau mengganti default file manager secara otomatis.

Mulai dengan preview satu komponen:

```sh
python3 scripts/restore-files.py micro
```

Selalu periksa dependensi dan panduan sebelum menambah `--apply`.
Git melacak sumber/riwayat; backup offline lengkap tetap terpisah:
`/home/alwi/.backup/fedora/portable-setup/terminal-current-20261202-125240`.
Jangan unggah folder backup utuh: ada history dan arsip SSH terenkripsi pada backup lain.

Capture memperbarui salinan terpilih dan checksum manifest. File baru/penghapusan
serta settings GNOME/dconf memerlukan penanganan terarah. Untuk Inshellisense,
pertahankan source dan patch kumulatif konsisten. Repository belum punya remote.
