# Pindah PC

Pasang program dari sumber yang sesuai OS tujuan; versi snapshot ada di dependencies.json.
Jangan menginstal seluruh daftar aplikasi historis. Font terminal disimpan di artefak
backup terpisah; cocokkan keluarga dengan `fc-match` sebelum mengharapkan ikon identik.

File sumber disimpan tanpa mengganti semua `/home/alwi` secara massal, kecuali
path portabel yang sudah dirapikan (`$HOME` untuk `herd-lite`/`bun` di `.zshrc`
dan `%h` di `ExecStart` `featherpad-theme-sync.service`). Tinjau `.zshrc`:
Linuxbrew, Volta, Cargo, asdf, inisialisasi Oh My Posh, fzf, serta nama kunci
SSH. Pasang dependensi yang dipakai atau sesuaikan hanya baris yang relevan.
Tidak ada private key dalam repository ini. Jangan mengganti login shell sebelum
startup Zsh yang dipulihkan diuji pada terminal terpisah.

FeatherPad memakai Flatpak `com.github.FeatherPad`. Unit
`featherpad-theme-sync.service` sudah memakai specifier systemd `%h` sehingga
tidak perlu edit HOME manual; tetap jangan aktifkan service sebelum uji
helper/template selesai.
Flatpak override disimpan sebagai referensi dan tidak diterapkan otomatis. Pengaturan
mode ditunda hingga FeatherPad ditutup; ini perilaku helper, bukan live repaint.

Nemo: user actions/scripts yang benar berada di `.local/share/nemo`, bukan legacy
`.config/nemo`. Prefs hanya dipulihkan bila schema/key/range tersedia. Status default
folder dan terminal dicatat, tidak diganti otomatis oleh restore-files.py.

GNOME: pasang ekstensi yang kompatibel dengan versi GNOME tujuan dari sumber masing-masing.
Kode ekstensi tidak dibundel. Preview settings tidak memasang atau mengaktifkannya.
Jangan menyalin setting GNOME global dari PC lama secara keseluruhan.

Preferensi Git di apps/git/preferences.json tidak berisi user.name/user.email.
Terapkan pilihan yang masih diperlukan secara manual; tentukan identitas di PC tujuan.
