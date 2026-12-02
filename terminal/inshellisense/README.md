# Inshellisense modifikasi

`source/` berasal dari release aktif, dengan generated build, node_modules, .theme-data,
.git dan workflow GitHub dikeluarkan. `control/` berisi tema, patch lengkap, updater dan
verifier. Paket sumber upstream tidak dimasukkan ke Git; ada pada backup eksternal.
Patch lengkap diverifikasi mereproduksi seluruh maintained source aktif; dua berkas
ikon/popup yang hilang pada patch lama sudah disertakan.

Node snapshot privat: 22.23.5; engines sumber menerima Node >=18 <23. Node proyek tidak
diubah. Binary node_modules berisi modul native; jangan anggap dapat dipindah ke ABI lain.

Preview pembangunan source dengan runtime Node kompatibel milik Anda:

```sh
python3 scripts/build-inshellisense.py --node-root /path/node-root --output /path/kandidat-baru
```

Tambahkan `--apply` hanya bila siap mengunduh dependensi melalui npm ci. Skrip memakai
lockfile, membangun dan memeriksa kandidat; tidak mengganti release aktif. Jalur
build online penuh (npm ci baru) belum diuji oleh audit ini. Audit membangun source
repo dengan dependensi snapshot yang sudah tersedia, tanpa network.

Untuk pemulihan offline gunakan paket terminal-current-20261202-125240 dan panduannya.
Untuk aktivasi kandidat source: simpan current/control/runtime sebelumnya, tempatkan
kandidat di `.local/share/inshellisense-themed/releases/`, pasang control dan runtime
kompatibel ke struktur yang dipakai launcher, regenerasi `init zsh` dengan IS_THEME_DATA
ke kandidat, lalu ganti symlink current hanya setelah verifier lulus. Jangan menghapus
release sebelumnya. Prosedur aktivasi ini tidak dijalankan oleh pembuatan repository.

Perintah baru pada PATH ditemukan saat mengetik (cache sekitar 2 detik); perubahan
permission/target dapat perlu 15 detik dan query berikutnya. Opsi/subcommand tetap
memerlukan spec; fungsi shell bukan executable PATH. Tidak ada shadow neon.
