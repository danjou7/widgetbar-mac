# WidgetBar for Mac

Aplikasi **Menu Bar native & super ringan (~200 KB)** untuk MacBook agar bisa memantau **Temperatur (SoC/CPU/Baterai)**, **Storage (Internal & Eksternal)**, **CPU**, **RAM**, **Jaringan**, dan **Baterai** langsung dari bar atas macOS — tanpa `sudo`, tanpa iklan, dan tanpa memenuhi Dock.

[![Download WidgetBar v1.0](https://img.shields.io/badge/Download-WidgetBar%20v1.0.zip-blue?style=for-the-badge&logo=apple)](https://github.com/danjou7/widgetbar-mac/releases/latest/download/WidgetBar-v1.0.zip)

---

## Fitur Utama

- **Tampilan Native Menu Bar**: Ikon SF Symbols & angka *monospaced* yang otomatis menyatu dengan tema Light/Dark macOS.
- **Pantau Temperatur Real-time**: Membaca sensor termal Apple Silicon langsung via IOKit HID (rata-rata & puncak SoC/CPU, baterai, SSD, grafik riwayat, serta daftar sensor detail).
- **Pantau Storage**: Menampilkan sisa kapasitas Macintosh HD langsung di Menu Bar, plus daftar semua drive eksternal lengkap dengan tombol buka di Finder & **Eject** cepat.
- **CPU & RAM**: Persentase User/System, tekanan memori, dan grafik sparkline langsung.
- **Jaringan & Baterai**: Kecepatan Download/Upload real-time, IP lokal, **Battery Health (%)**, **Cycle Count**, dan daya (Watt).
- **Kustomisasi Mudah**: Pilih indikator mana saja yang tampil di Menu Bar, atur interval update (`1 / 2 / 5 detik`), dan aktifkan **Jalankan saat Login**.

## Persyaratan Sistem

- **MacBook Apple Silicon** (M1 / M2 / M3 / M4)
- **macOS 14 (Sonoma)** atau lebih baru

---

## Cara Install (Mudah — Tanpa Terminal)

1. **Download:** Klik tombol biru di atas atau [Download WidgetBar-v1.0.zip](https://github.com/danjou7/widgetbar-mac/releases/latest/download/WidgetBar-v1.0.zip).
2. **Ekstrak:** Buka folder **Downloads**, lalu klik 2x file `WidgetBar-v1.0.zip` hingga muncul aplikasi **`WidgetBar`**.
3. **Pindahkan:** Geser (drag) **`WidgetBar`** ke folder **Applications**.
4. **Buka Pertama Kali:** Klik 2x **`WidgetBar`** di folder **Applications**.
   - Jika muncul pop-up *"Apple could not verify WidgetBar"* atau *"Not Opened"*, ini **normal** untuk semua aplikasi gratis di luar App Store (belum terdaftar Apple Developer berbayar). Cukup klik **Done / OK**.
5. **Izinkan Sekali Saja:**
   - Buka **System Settings** (Pengaturan Sistem) → **Privacy & Security** (Privasi & Keamanan).
   - Scroll ke bawah hingga terlihat *"WidgetBar was blocked..."* → klik **Open Anyway** → konfirmasi dengan Touch ID / password Mac.
6. **Selesai!** Ikon temperatur, storage, CPU & RAM akan langsung muncul di Menu Bar kanan atas.

### Mengaktifkan Auto-Start (Otomatis Nyala Saat MacBook Aktif)
- Klik ikon **WidgetBar** di Menu Bar → buka tab **Pengaturan** → aktifkan **Jalankan saat Login**.

---

### Troubleshooting (Jika Muncul Pesan *"WidgetBar is damaged"*)
Pada sebagian versi macOS Sequoia, Gatekeeper bisa menampilkan pesan *"damaged"* untuk aplikasi gratis dari internet. Solusinya (1 perintah di **Terminal**):

```bash
xattr -cr /Applications/WidgetBar.app && open /Applications/WidgetBar.app
```

---

## Build Sendiri dari Source Code (Opsional)

Kode sumber 100% terbuka (pure Swift / SwiftUI, tanpa dependensi eksternal) sehingga siapa pun bisa memeriksa dan mengompilasinya sendiri:

```bash
git clone https://github.com/danjou7/widgetbar-mac.git
cd widgetbar-mac
chmod +x build_app.sh
./build_app.sh
open WidgetBar.app
```

## Lisensi

Gratis untuk penggunaan pribadi & open-source.
