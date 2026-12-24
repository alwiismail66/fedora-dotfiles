# Capture konfigurasi aktif ke Git

Kembali ke [README — halaman depan](README.md).

Capture adalah penyalinan terarah dari file yang sedang dipakai aplikasi ke salinan
repository. Arah ini kebalikan restore; file asli tidak ditulis. Jalankan dari folder
repository. Python 3.11+ diperlukan; tidak perlu sudo.

## Contoh sehari-hari

1. Edit tema Oh My Posh asli, coba sampai sesuai.
2. Preview opsional: `python3 scripts/capture.py oh-my-posh`.
3. Perbarui repository: `python3 scripts/capture.py oh-my-posh --apply`.
4. Periksa `git diff`, lalu `git add .` dan `git commit -m "Update prompt colors"`.

Ganti nama komponen untuk WezTerm, misalnya:
`python3 scripts/capture.py wezterm --apply`.
Bila tidak ada perubahan, perintah tidak memperbarui manifest/timestamp.
Tidak ada commit/push otomatis, dan tidak ada sinkronisasi berjalan di latar belakang.

## Pilihan komponen

| Nama | Yang dicapture |
|---|---|
| oh-my-posh | Tema aktif yang sudah terdaftar |
| wezterm | Config, helper dan file plugin terdaftar |
| zsh | Dotfile dan file plugin terdaftar |
| tmux | Profil ssh.conf dan tmux-session |
| micro | Settings, bindings dan plugin terdaftar; history tidak disertakan |
| pgcli | Config; bagian DSN/tunnel/query terisi ditolak untuk review manual |
| nemo | User actions/scripts, helper terminal dan ekstensi Python terdaftar |
| featherpad | Config, palet, template, helper dan service terdaftar |
| inshellisense-theme | theme.toml saja; bukan sumber/patch/build/dependensi |

Daftar file dibatasi manifest.json. Capture tidak memindai seluruh HOME, tidak
menambah file baru, tidak menghapus file repository, dan tidak menyegarkan settings
Nemo/GNOME dconf atau Flatpak override. Sumber hilang akan menghentikan capture,
bukan dianggap perintah penghapusan. GNOME, Git preferences, versi dependensi dan
sumber modifikasi Inshellisense tetap memerlukan audit/pembaruan terarah.

Khusus kode Inshellisense, source dan patch kumulatif harus dibandingkan/diperbarui
bersama. Capture tema tidak menyentuh patch lengkap yang sudah diperbaiki.

## Perlindungan dan batas

- Preview default tidak menulis file. `--apply` menulis ke repository saja.
- Bila salinan repository punya edit yang tidak cocok dengan checksum terakhir dan
  berbeda dari sumber aktif, capture berhenti; selesaikan edit tersebut dahulu.
- Semua perubahan diperiksa sebelum menulis, termasuk JSON/Python/TOML yang berubah,
  pola kredensial umum, DSN pgcli dan daftar recentFiles FeatherPad.
- Khusus FeatherPad, runtime state dibersihkan otomatis saat capture (file asli
  tetap utuh): `fp.conf` mengosongkan `recentFiles`/`lastFiles`/`searchHistory`/
  `replaceHistory` dan mempertahankan nilai `[window]` `max`/`size` yang sudah
  tersimpan di repository; `kdeglobals` membuang section `[KFileDialog Settings]`.
  Pemanggilan langsung `validate()` tetap menolak history pribadi yang belum
  disanitasi.
- Biner/aset yang sudah identik dibiarkan. Perubahan binary/aset memerlukan review manual.
- Pola deteksi bukan jaminan semua bentuk rahasia terdeteksi; `git diff` tetap diperlukan.
- Checksum, mode dan sumber file yang berubah diperbarui. Field `captures` mencatat
  waktu dan `behavior_retested=false`: capture tidak membuktikan perilaku aplikasi.
- Capture bersamaan memakai lock. Jika penulisan gagal biasa, payload yang sudah
  diganti dipulihkan. Mati listrik/kill paksa di tengah banyak file tidak dijamin
  transaksional; periksa git diff dan manifest sebelum mencoba lagi.
- Untuk HOME lain gunakan `--source-home /path/home` secara eksplisit. Tidak ada
  penggantian path HOME global di dalam isi konfigurasi.

## Validasi skrip

`python3 -m unittest discover -s tests -v`

Tes memakai fixture sementara, bukan mengedit konfigurasi aktif. Lihat
[capture-validation.json](docs/capture-validation.json) untuk hasil dan batas pengujian.
