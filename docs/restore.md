# Pemulihan dan rollback

1. Salin/clone repository; periksa manifest dan dependensi. Tidak ada remote awal.
2. Preview satu komponen, misalnya `python3 scripts/restore-files.py micro`.
3. Sesudah meninjau, jalankan perintah sama dengan `--apply`.
4. Untuk HOME berbeda/direktori uji tambahkan `--target /path/tujuan` dan pengakuan
   `--accept-host-paths`. Ini hanya mengakui review; tidak mengganti path otomatis.
5. Berkas lama disalin dahulu ke `<target>/.fedora-setup-before/<waktu>/` dengan path
   yang sama. Symlink tujuan ditolak. File lain tidak dihapus.
6. Rollback file: tutup aplikasi, pulihkan file yang tertimpa dari snapshot. File baru
   yang sebelumnya tidak ada harus dihapus sendiri berdasarkan manifest; tidak ada
   rollback global otomatis. Jangan menghapus seluruh direktori konfigurasi.
7. Pengaturan Nemo/GNOME terpisah: `/usr/bin/python3 scripts/restore-settings.py nemo`
   atau `gnome` adalah preview. `--apply` menyimpan user-values sebelumnya dan hanya
   memulihkan schema/key/range yang kompatibel. Ekstensi tidak diaktifkan/dipasang.
8. Untuk rollback settings, nilai previous=null berarti reset key, bukan string null.
   Gunakan backup previous-values.json sebagai panduan; tidak ada reset desktop global.

WezTerm perlu font dan plugin yang tercatat. tmux opsional; persistensi job SSH harus
berjalan di server tujuan. Restore komponen inshellisense hanya menyalin launcher dan
autostart, bukan runtime/app; ikuti README komponen sebelum menjalankannya.

FeatherPad: setelah menyalin file, periksa ExecStart HOME dan Flatpak override; baru
pertimbangkan daemon-reload serta aktivasi service secara manual. Skrip tidak
mengaktifkan service atau mengubah default file manager/tema desktop.

Pindahkan repository lengkap beserta .git atau gunakan git clone. Jangan mengandalkan
git archive untuk seluruh payload: beberapa plugin vendor mempunyai export-ignore.
Gunakan paket backup khusus untuk pemulihan berbasis arsip.
