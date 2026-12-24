# Panduan pemulihan

Mulai dengan preview dan pulihkan satu komponen pada satu waktu. Daftar aplikasi,
font, dan ekstensi GNOME yang dibutuhkan ada di [PACKAGES.md](PACKAGES.md). Detail
rollback, settings Nemo/GNOME, dan batasan lintas PC ada di
[panduan lengkap](docs/restore.md).

```sh
# Contoh preview
python3 scripts/restore-files.py micro

# Setelah meninjau hasil dan dependensi
python3 scripts/restore-files.py micro --apply
```

File yang tertimpa disalin ke `.fedora-setup-before/<waktu>/`. Periksa panduan
portability sebelum menjalankan pada PC atau HOME berbeda. Pemulihan tidak otomatis
memasang paket, mengaktifkan service/extension, atau mengganti tema desktop.

Capture berjalan arah sebaliknya, dari konfigurasi aktif menuju salinan Git:
[panduan capture](CAPTURE.md).
