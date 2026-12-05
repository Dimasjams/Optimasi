<h1 align="center">Optimasi</h1>

<p align="center">
  <b>Skrip optimasi Windows 11 yang menunjukkan apa yang sedang dikerjakannya.</b>
  <br/>
  Profil CPU untuk editing, pembersihan jaringan, uninstall sampai bersih, codec, dan proxy video —
  semuanya dengan progress bar berwarna, log perubahan, dan tombol batal.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Windows-11-0078D4?style=flat&logo=windows11&logoColor=white" alt="Windows 11"/>
  <img src="https://img.shields.io/badge/Shell-Batch%20%2B%20PowerShell-4D4D4D?style=flat&logo=powershell&logoColor=white" alt="Batch + PowerShell"/>
  <img src="https://img.shields.io/badge/Skrip-15-2563C9?style=flat" alt="15 skrip"/>
  <img src="https://img.shields.io/badge/Installer-1.0.0.0-9999FF?style=flat&logo=windows&logoColor=white" alt="Installer 1.0.0.0"/>
  <img src="https://img.shields.io/badge/Bahasa-Indonesia-66CF4F?style=flat" alt="Bahasa Indonesia"/>
  <img src="https://img.shields.io/badge/Tampilan-progress%20bar%20ANSI-111114?style=flat" alt="Progress bar ANSI"/>
  <img src="https://img.shields.io/badge/Lisensi-MIT-F4F5F7?style=flat&labelColor=111114" alt="MIT"/>
</p>

Kumpulan skrip yang saya pakai sendiri untuk merawat satu PC editing: mengubah profil daya CPU
sebelum render, membersihkan jaringan, mencabut aplikasi "pembersih" sampai akarnya, memasang
codec, dan membuat proxy untuk footage yang terlalu berat didecode.

- **Tidak ada langkah yang diam-diam.** Setiap skrip menampilkan `[n/total]`, progress bar berwarna,
  nama langkah, status `[OK]` / `[ADA]` / `[GAGAL]`, dan durasinya. Judul jendela ikut berubah.
- **Selalu ada jalan kembali.** Setiap perubahan dicatat ke `log-perubahan.txt` beserta nilai
  **[SEBELUM]**-nya, dan setiap profil CPU punya skrip pembatal.
- **Satu blok, semua skrip.** Progress bar, penghitung langkah, jam dan log adalah satu set
  subrutin bersama (`:awal :maju :ringkasan :bar :jam :log`) yang ditempel di akhir tiap `.bat`.

> [!IMPORTANT]
> Skrip ini mengubah setelan sistem: power plan, registry, file `hosts`, dan menghapus aplikasi.
> Jalankan **Klik kanan › Run as administrator**, dan baca isi skripnya dulu. Nilai bawaan
> (misalnya `D:\Proxy-HEVC`) mengikuti PC saya — sesuaikan sebelum dipakai.

```text
┌──────────────────────────────────────────────────────────────────────┐
│  cpu-editing.bat                                      14:57:27       │
│  Komputer / user : DESKTOP-XXXX / nama-user                          │
│  Jumlah langkah  : 11      Log : ...\log-perubahan.txt               │
├──────────────────────────────────────────────────────────────────────┤
│  [SEBELUM]                                                           │
│    Power plan           : 381b4222-...  (Balanced)                   │
│    Batas maks CPU       : 100                                        │
│    Boost mode 0 s/d 4   : 3                                          │
│    EPP 0 sama performa  : 10                                         │
├──────────────────────────────────────────────────────────────────────┤
│  [ 4/11] ██████████████████░░░░░░░░░░░░░░░░░░░  36%                  │
│          Buat power plan "Video Editing"            [OK]     0,8 s   │
│  [ 5/11] ███████████████████████░░░░░░░░░░░░░░  45%                  │
│          Matikan core parking                       [ADA]    0,1 s   │
├──────────────────────────────────────────────────────────────────────┤
│  Ringkasan : 9 berhasil · 2 dilewati · 0 gagal      total 6,4 s      │
└──────────────────────────────────────────────────────────────────────┘
```

---

## Isi

- [Profil CPU](#profil-cpu)
- [Jaringan](#jaringan)
- [NetSpeed](#netspeed)
- [Uninstall bersih](#uninstall-bersih)
- [Media dan render](#media-dan-render)
- [Pemasangan](#pemasangan)
- [Tampilan progress](#tampilan-progress)
- [Struktur proyek](#struktur-proyek)
- [Catatan privasi](#catatan-privasi)
- [Lisensi](#lisensi)

---

## Profil CPU

Lima profil daya untuk satu mesin yang dipakai bergantian untuk render, kerja ringan, dan diam.
Masing-masing menyimpan nilai lama ke log sebelum mengubah apa pun.

| Skrip | Yang dilakukan | Kembalikan dengan |
|---|---|---|
| [`cpu-editing.bat`](cpu-editing.bat) | Membuat power plan tersendiri **Video Editing** (salinan Balanced) lalu mengaktifkannya: EPP 0, boost *Aggressive*, tanpa core parking, HDD tidak tidur, PCIe tanpa hemat daya, PC tidak sleep saat render. Aplikasi editing (Resolve, After Effects, Premiere, Blender, C4D) dibebaskan dari throttle Windows saat jendelanya di belakang, dan diberi prioritas *Above Normal*. | `cpu-editing-batal.bat` |
| [`cpu-editing-batal.bat`](cpu-editing-batal.bat) | Kembali ke Balanced, throttle dan prioritas aplikasi normal lagi. Power plan **Video Editing** tetap disimpan (tidak aktif) agar bisa dipilih kapan saja. | — |
| [`cpu-boost-halus.bat`](cpu-boost-halus.bat) | Boost tetap aktif tapi tidak seagresif bawaan: EPP 10 → 50. Untuk pemakaian harian. | `cpu-normal.bat` |
| [`cpu-tenang.bat`](cpu-tenang.bat) | Menenangkan kipas: Balanced + batas boost 99%, cukup untuk menahan lonjakan clock yang memicu kipas. | `cpu-normal.bat` |
| [`cpu-normal.bat`](cpu-normal.bat) | Boost penuh 100% dan EPP kembali ke 10 — setelan bawaan Windows. | — |

> [!TIP]
> Batas boost **99%** bukan salah tulis. Nilai di bawah 100 membuat Windows berhenti memakai
> *turbo boost* sepenuhnya, jadi clock berhenti naik-turun tiap detik dan kipas ikut tenang —
> efeknya jauh lebih besar daripada selisih 1% performanya.

---

## Jaringan

| Skrip | Yang dilakukan |
|---|---|
| [`flush-network-aman.bat`](flush-network-aman.bat) | Flush dan refresh jaringan **tanpa** `netsh int ip reset` dan **tanpa** reset firewall — dua perintah yang sering dianjurkan di internet tapi bisa memutus VPN, adapter virtual, dan aturan firewall aplikasi. |
| [`internet-bersih.bat`](internet-bersih.bat) | Membersihkan file `hosts` dari entri blokir, flush DNS, lalu merapikan setelan DNS. Mencadangkan `hosts` lebih dulu ke `hosts-cadangan\hosts-<tanggal>.bak`. |

---

## NetSpeed

[`netspeed-tray.ps1`](netspeed-tray.ps1) — penunjuk kecepatan unduh/unggah yang menempel di taskbar,
dua baris seperti jam Windows. Dijalankan lewat [`netspeed-jalankan.bat`](netspeed-jalankan.bat)
tanpa jendela konsol.

```text
                                        ┌──────────────┐
  taskbar  …  ⌃  🔊  📶  🔋            │ ↓  12,4 MB/s │   21.04
                  ▲                     │ ↑   0,8 MB/s │   05/12/2026
                  └─ posisi otomatis:   └──────────────┘
                     tepat di kiri area tray, ikut bergeser
                     bila jumlah ikon tray berubah
```

- **Posisi otomatis** di kiri area tray (tombol `⌃`), bergeser sendiri saat ikon tray bertambah.
  Bar juga bisa diseret manual, dan posisinya tersimpan.
- **Klik kiri** membuka grafik 60 detik terakhir; **klik kanan** membuka menu.
- **Sembunyi sendiri** saat ada aplikasi layar penuh, jadi tidak muncul di atas game atau preview.
- Tampilan diatur dari menu: ukuran ikon, gaya, layout, huruf (termasuk huruf pixel), dan warna.
  Pilihan tersimpan di `netspeed-setelan.txt`.

Salin [`netspeed-setelan.contoh.txt`](netspeed-setelan.contoh.txt) menjadi `netspeed-setelan.txt`
untuk memulai dengan setelan bawaan, atau biarkan skripnya membuat sendiri.

---

## Uninstall bersih

Uninstaller bawaan aplikasi "pembersih" justru sering meninggalkan service, scheduled task, kunci
registry, dan folder `ProgramData` yang masih jalan setelah aplikasinya hilang. Tiga skrip ini
menjalankan uninstaller resminya lebih dulu, lalu menyapu sisanya satu per satu dengan status
per item.

| Skrip | Sasaran | Catatan |
|---|---|---|
| [`hapus-ccleaner.bat`](hapus-ccleaner.bat) | CCleaner 7 + komponen pembaru Icarus | **Recuva dan Speccy tidak disentuh**, walau satu penerbit dan satu folder induk |
| [`hapus-glary.bat`](hapus-glary.bat) | Glary Utilities | Termasuk service, scheduled task, registry, dan folder sisa |
| [`hapus-overwolf.bat`](hapus-overwolf.bat) | Overwolf | Termasuk app yang terpasang di dalamnya |

---

## Media dan render

| Skrip | Yang dilakukan |
|---|---|
| [`codec-mac.bat`](codec-mac.bat) | Memasang codec agar Windows bisa memutar format yang biasanya hanya lancar di macOS: HEVC/H.265, AV1, VP9, MPEG-2, HEIC/HEIF, RAW kamera, dan ProRes (lewat K-Lite + FFmpeg). Semua dari **Microsoft Store / winget resmi** — skrip menampilkan versi, penerbit, URL unduhan, folder unduh, dan folder pasang tiap paket. |
| [`proxy-resolve.bat`](proxy-resolve.bat) | Membuat proxy setengah resolusi untuk footage yang berat didecode (mis. Sony H.264 4:2:2 10-bit 4K) agar preview DaVinci Resolve lancar. |
| [`resolve-stabil.ps1`](resolve-stabil.ps1) | Mematikan overclock GPU di MSI Afterburner dan mengembalikan power plan ke Balanced — dua penyebab paling umum Resolve menutup sendiri saat render. Batalkan dengan `-Undo`. |

### proxy-resolve.bat

```text
  seret folder footage  ──►  proxy-resolve.bat
                                   │
                    ┌──────────────┴──────────────┐
            hevc_nvenc tersedia?           tidak tersedia
                    │                             │
          HEVC Main10 4:2:0               ProRes 422 Proxy
          D:\Proxy-HEVC\<proyek>          D:\Proxy\<proyek>
```

- **Format**: HEVC lewat `hevc_nvenc` (GPU) secara bawaan, otomatis turun ke **ProRes 422 Proxy**
  bila encoder NVENC tidak ada. Ubah lewat variabel `PROXYFMT` di baris 15.
- **Cara pakai**: seret folder footage ke file `.bat`-nya, atau jalankan lalu tempel path folder.
  Argumen kedua (opsional) menentukan folder tujuan.
- **Bisa dihentikan**: proxy yang sudah ada dilewati, jadi `Ctrl+C` lalu jalankan lagi akan
  melanjutkan dari tempat berhenti, bukan mengulang dari awal.
- **Tidak perlu Administrator.** Butuh `ffmpeg` dan `ffprobe` di PATH.

---

## Pemasangan

Dua cara: pakai installer, atau langsung dari folder hasil clone.

### Installer

Unduh `Optimasi-Setup-v1.0.0.0.exe` dari [Releases](https://github.com/Dimasjams/Optimasi/releases),
jalankan, selesai. Installer-nya **per-user** dan tidak meminta Administrator saat memasang —
hak Administrator baru diminta lewat UAC saat skrip yang membutuhkannya dijalankan.

| Yang dipasang | Ke mana |
|---|---|
| 15 skrip + `optimasi-menu.bat` | `%LOCALAPPDATA%\Programs\Optimasi` (bisa diubah ke Program Files di wizard) |
| Pintasan **Optimasi**, **NetSpeed**, **Proxy untuk DaVinci Resolve**, **README** | Start Menu |
| Ikon Desktop, NetSpeed saat Windows mulai | opsional, bawaannya mati |

Uninstall lewat **Settings › Apps** akan ikut menghapus `log-perubahan.txt`,
`netspeed-setelan.txt`, `netspeed-posisi.txt`, dan folder `hosts-cadangan` yang terbentuk
saat skrip dijalankan.

> [!NOTE]
> Pemasangan per-user dipilih dengan sengaja: `netspeed-tray.ps1` menulis setelan dan posisinya
> di samping file skripnya sendiri, dan skrip itu berjalan **tanpa** Administrator. Dipasang di
> `Program Files`, penulisan itu akan gagal diam-diam.

### Menu Optimasi

Pintasan **Optimasi** membuka satu menu berisi semua skrip. Menu inilah yang menaikkan hak
akses: pilihan yang butuh Administrator dijalankan lewat `Start-Process -Verb RunAs`, sedangkan
NetSpeed dan pembuat proxy dijalankan biasa.

```text
   OPTIMASI  1.0.0.0
   ------------------------------------------------------------

   Profil CPU
     1  Editing / render          profil daya khusus render
     2  Batalkan profil editing   kembali ke Balanced
     3  Boost halus               harian, EPP 50
     4  Tenang                    kipas senyap, boost 99%
     5  Normal                    setelan bawaan Windows

   Jaringan
     6  Flush jaringan aman       tanpa reset TCP/IP
     7  Bersihkan hosts + DNS     cadangan dibuat dulu
     8  NetSpeed di taskbar       tanpa Administrator

   Uninstall bersih
     9  CCleaner        10  Glary        11  Overwolf

   Media
     12 Pasang codec              winget / Microsoft Store
     13 Buat proxy Resolve        tanpa Administrator
     14 Stabilkan Resolve         matikan OC GPU

   Lain-lain
     L  Buka log perubahan        F  Buka folder        K  Keluar

   Pilih: _
```

### Tanpa installer

```powershell
git clone https://github.com/Dimasjams/Optimasi.git
cd Optimasi
```

Lalu **klik kanan** skrip yang diinginkan > **Run as administrator**, atau jalankan
`installer\optimasi-menu.bat` yang sudah menangani UAC sendiri. Untuk yang `.ps1`:

```powershell
powershell -ExecutionPolicy Bypass -File resolve-stabil.ps1
```

Semua hasil ditambahkan ke `log-perubahan.txt` di folder yang sama, termasuk nilai
**[SEBELUM]** tiap setelan - itulah acuan untuk mengembalikan keadaan secara manual.

### Membangun installer sendiri

Butuh Inno Setup 6:

```powershell
winget install JRSoftware.InnoSetup
installer\build-installer.bat
```

Hasilnya di `installer\dist\Optimasi-Setup-v1.0.0.0.exe`. Nomor versi diatur di satu tempat,
`#define VersiApp` pada [`installer/Optimasi.iss`](installer/Optimasi.iss) - nama file keluaran
dan metadata versi pada `.exe` ikut dari situ.

---

## Tampilan progress

Semua `.bat` memakai satu set subrutin yang sama di akhir file, jadi tampilannya seragam:

| Subrutin | Tugas |
|---|---|
| `:awal` | Header: nama skrip, waktu, komputer/user, jumlah langkah, lokasi log |
| `:maju` | Naik satu langkah: `[n/total]`, progress bar, persen, nama langkah, judul jendela |
| `:bar` | Menggambar bar dengan warna latar ANSI (bukan karakter blok, jadi mulus di semua font) |
| `:jam` | Mengukur durasi per langkah |
| `:ringkasan` | Total berhasil / dilewati / gagal + waktu keseluruhan |
| `:log` | Menulis baris yang sama ke `log-perubahan.txt`, tanpa kode warna |

Jumlah langkah tidak ditulis manual — dihitung otomatis oleh `findstr` dari banyaknya `call :maju`
di dalam file, sehingga menambah satu langkah tidak membuat persennya salah.

> [!NOTE]
> Semua `.bat` **wajib** disimpan dengan akhiran baris CRLF. File dengan LF saja membuat
> `call :label` gagal dengan pesan *"cannot find the batch label"* — penyebab yang mudah terlewat
> bila diedit di editor Linux atau lewat Git tanpa `.gitattributes`.

---

## Struktur proyek

```text
Optimasi/
├── cpu-editing.bat            profil daya untuk render
├── cpu-editing-batal.bat      pembatalnya
├── cpu-boost-halus.bat        boost harian
├── cpu-tenang.bat             kipas senyap
├── cpu-normal.bat             kembali ke bawaan
├── flush-network-aman.bat     flush DNS tanpa reset TCP/IP
├── internet-bersih.bat        bersihkan hosts + rapikan DNS
├── netspeed-tray.ps1          penunjuk kecepatan di taskbar
├── netspeed-jalankan.bat      menjalankannya tanpa jendela
├── netspeed-setelan.contoh.txt
├── hapus-ccleaner.bat         uninstall + sapu sisa
├── hapus-glary.bat
├── hapus-overwolf.bat
├── codec-mac.bat              codec via winget / Store
├── proxy-resolve.bat          proxy HEVC / ProRes
├── resolve-stabil.ps1         matikan OC GPU, Balanced
├── installer/
│   ├── Optimasi.iss           skrip Inno Setup (versi di #define VersiApp)
│   ├── optimasi-menu.bat      menu + penaikan hak UAC
│   ├── installer-sebelum.txt  peringatan yang tampil di wizard
│   └── build-installer.bat    cari ISCC.exe lalu build ke dist\n└── .claude/CLAUDE.md          konvensi untuk kontributor
```

---

## Catatan privasi

`log-perubahan.txt` memuat nama user, path absolut, daftar software terpasang, dan isi file
`hosts` komputer yang menjalankannya. File itu beserta cadangan `hosts`, shortcut `.lnk`, dan
tangkapan layar sudah masuk [`.gitignore`](.gitignore) — biarkan tetap di sana.

---

## Lisensi

[MIT](LICENSE). Dipakai sendiri di satu PC editing; tidak ada jaminan apa pun untuk mesin lain.
