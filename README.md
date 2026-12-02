# Fedora setup

Konfigurasi terpilih dari laptop aktif Alwi, diaudit 2 Desember 2026. Repository ini
memisahkan sumber yang dipelihara dari arsip backup dan tidak menyalin seluruh
`.backup/fedora`. Tidak ada instalasi ulang konfigurasi ke laptop selama pembuatannya.

- [Hasil audit dan batas bukti](docs/audit.md)
- [Dependensi dan versi](docs/dependencies.json)
- [Pindah PC / penyesuaian HOME](docs/portability.md)
- [Pemulihan dan rollback](docs/restore.md)
- [Shortcut terminal](docs/shortcuts/report.html) — inventaris pengujian sebelumnya, bukan audit fisik baru.
- [Inshellisense modifikasi](terminal/inshellisense/README.md)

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

## Perubahan berikutnya

Setelah mengedit konfigurasi aktif, salin hanya perubahan yang dimaksud ke lokasi
komponen terkait, periksa `git diff`, perbarui checksum terkait di `manifest.json`,
jalankan pemeriksaan yang terdampak, lalu commit. Manifest bukan sinkronisasi otomatis.
Untuk Inshellisense, pertahankan source dan patch kumulatif konsisten. Jangan
menjalankan `npm update` pada instalasi aktif untuk mempertahankan modifikasi.
Tidak ada remote atau upload yang dikonfigurasi pada repository ini.
