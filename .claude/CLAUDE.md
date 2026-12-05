# Optimasi
Kumpulan skrip .bat/.ps1 untuk optimasi Windows 11 (CPU, jaringan, uninstall, codec).
Bahasa UI & komentar: Indonesia.

# Konvensi .bat
- Simpan dengan CRLF (LF-only membuat `call :label` gagal: "cannot find the batch label").
- Wajib cek admin (`net session`), catat hasil ke log-perubahan.txt lewat `:log`, status [OK]/[ADA]/[GAGAL].
- Tampilkan progress visual: progress bar ANSI berwarna, [n/total] + %, judul jendela, versi, sumber,
  URL unduhan, folder unduh (%TEMP%\WinGet), folder pasang, durasi per langkah, ringkasan akhir.
- Contoh lengkap: codec-mac.bat (winget + Microsoft Store).
- Skrip lain memakai blok bersama di akhir file (:awal :maju :ringkasan :bar :jam :log).
  `call :awal` sebelum log pertama, `call :ringkasan` sebelum "Selesai"; helper langkah memanggil
  `    call :maju` (menjorok = tidak dihitung). Langkah di luar helper: `call :maju "..."` di kolom 0.
  Total langkah dihitung otomatis oleh findstr.
- Di for-loop .bat jangan pakai huruf variabel yang juga modifier (d p n x f s a t z).

# Privasi
Jangan commit log-perubahan.txt, cadangan hosts, .lnk, atau tangkapan layar: semuanya memuat
nama user, path absolut, dan daftar software komputer yang menjalankan skrip. Lihat .gitignore.

# Installer
Inno Setup 6: installer\Optimasi.iss. Nomor versi hanya di `#define VersiApp`; build dengan installeruild-installer.bat (hasil ke installer\dist, tidak di-commit).
Pemasangan per-user ke %LOCALAPPDATA%\Programs\Optimasi: netspeed-tray.ps1 menulis setelan/posisi di $PSScriptRoot dan jalan tanpa admin, jadi Program Files akan gagal menulis.
Skrip tidak menaikkan hak sendiri (hanya cek `net session`), jadi elevasi ditangani optimasi-menu.bat lewat Start-Process -Verb RunAs.
