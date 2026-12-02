# Audit konfigurasi aktif — 2 Desember 2026

## Masuk repository dan dasar pemilihannya

| Komponen | Bukti | Batas |
|---|---|---|
| Terminal | Snapshot aktif terbaru diverifikasi; sumber Inshellisense dibangun ulang dari repository, enam verifier dan 95 tes | Tidak menguji ulang setiap shortcut fisik atau login shell |
| Micro | Config JSON + plugin runit/wc aktif; uji PTY terpisah | Lihat runtime-validation.json untuk hasil aktual; bukan seluruh kombinasi filetype |
| pgcli | Parser aplikasi berhasil, semua key dikenali; bagian DSN/tunnel/query kosong | Tidak menyambungkan database atau menguji query |
| Nemo/PeaZip | Nemo default folder; tujuh actions valid, dependensi tersedia; edit/cancel/remove symlink pada fixture dan kutipan cwd launcher diuji | Tidak mengklik menu GUI atau mengompres arsip melalui PeaZip pada audit ini |
| FeatherPad | Flatpak terpasang, service tema aktif/enabled; transformasi terang/gelap mempertahankan setting lain | Tidak mengganti mode desktop atau memaksa aplikasi ditutup |
| GNOME | 29 ekstensi berstatus ACTIVE; settings user bertipe/range valid saat capture | ACTIVE bukan pengujian seluruh fitur; versi GNOME PC tujuan wajib kompatibel |
| Git | Enam preferensi nonidentitas dibaca dari config aktif | Tidak ada tes autentikasi atau perubahan config Git global |

Lihat [validation.json](validation.json), [runtime-validation.json](runtime-validation.json),
[manifest](../manifest.json), serta versi/dependensi. Skrip pemulihan diuji pada HOME
sementara; file aslinya tidak diganti. Pengaturan dconf tidak diterapkan ke sesi aktif.

## Dikeluarkan

- Seluruh backup mentah PC lama (`configs/`, `scripts/`, `lists/`, `themes-icons/`) sebagai sumber otomatis.
- Skrip Nemo lama di `.config/nemo`, editlineft Micro yang dinonaktifkan, eksperimen password/shadow/tema yang dikembalikan.
- Empat entri GNOME tanpa status ACTIVE: always-indicator, dua notification-icons, Vitals. UUID tepat tercatat di extensions.json.
- Seluruh private key, SSH config/identitas, pairing GSConnect, token, history, log, cache, bookmark dan daftar berkas terbaru.
- Service `hrd-preview.service`, dependencies/data proyek, konfigurasi database, sesi tmux/resurrect hidup.
- Runtime Node, node_modules, binary RPM/font dan arsip backup besar. Gunakan artefak eksternal yang tercatat.
- Generator tema FeatherPad lama berpath hardcoded yang tidak diperlukan untuk menjalankan service; palet dan template aktif tetap disertakan.

## Temuan yang tidak boleh dilabeli selesai

- Patch Inshellisense lama tidak memuat modernIcons.ts dan popupNeon.ts. Repository
  memakai patch lengkap hasil perbaikan paket terbaru; kecocokannya terhadap seluruh
  maintained source aktif diverifikasi ulang. Patch pada instalasi aktif tidak diubah.
- Nemo memakai exec nemo-wezterm serta exec-arg `start --`. Wrapper dengan cwd spasi
  diuji terpisah; klik toolbar aktual belum diuji. Setting terminal disimpan sebagai
  referensi, tidak otomatis dipulihkan.
- Konfigurasi WezTerm mempertahankan Ctrl+C sebagai CopyTo. Ini menutup SIGINT normal
  pada kombinasi tersebut. Tidak diperbaiki oleh audit repository ini.
- Nama kunci SSH/path tooling dalam Zsh tetap berupa referensi, bukan kredensial.
  Startup lintas PC memerlukan peninjauan, tidak dijanjikan langsung identik.
- Tidak ada klaim semua komponen sudah diuji pada Fedora/PC baru.
