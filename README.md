# WidgetBar for Mac

Aplikasi **Menu Bar native & ringan untuk macOS** untuk memantau **Temperatur (SoC/CPU/Baterai)**, **Storage (Internal & Eksternal)**, **CPU**, **RAM**, **Jaringan**, dan **Baterai** langsung dari bar atas MacBook Anda — tanpa perlu akses `sudo` dan tanpa memenuhi Dock.

## Fitur Utama

- **Tampilan Native Menu Bar**: Menggunakan ikon SF Symbols & angka *monospaced* yang otomatis menyatu dengan tema Light/Dark macOS.
- **Pantau Temperatur Real-time**: Membaca sensor termal Apple Silicon secara langsung via IOKit HID (rata-rata & puncak SoC/CPU, baterai, SSD, grafik riwayat, serta daftar detail sensor).
- **Pantau Storage**: Menampilkan sisa ruang penyimpanan Macintosh HD langsung di bar atas, plus daftar semua drive eksternal dengan tombol buka di Finder dan **Eject** cepat.
- **CPU & RAM**: Persentase penggunaan User/System, tekanan memori, dan grafik sparkline langsung.
- **Jaringan & Baterai**: Kecepatan Download/Upload real-time, IP lokal, **Battery Health (%)**, **Cycle Count**, dan daya (Watt).
- **Bisa Dikustomisasi**: Pilih indikator apa saja yang ingin ditampilkan di Menu Bar, atur interval refresh (`1 / 2 / 5 detik`), dan aktifkan **Jalankan saat Login**.

## Persyaratan Sistem

- **macOS 14 (Sonoma)** atau lebih baru
- **Apple Silicon** (M1 / M2 / M3 / M4)

---

## Cara Install & Mengaktifkan

1. Unduh file **`WidgetBar-v1.0.zip`** dari halaman [**Releases**](../../releases/latest).
2. Ekstrak file zip tersebut, lalu pindahkan **`WidgetBar.app`** ke folder **Applications** (`/Applications`).
3. **Buka Aplikasi Pertama Kali:**
   Karena aplikasi ini gratis/open-source dan belum ditandatangani dengan sertifikat *Apple Developer ID* berbayar, macOS akan menampilkan peringatan keamanan (*Gatekeeper*) pada pembukaan pertama.

   - **Cara Termudah (via Terminal):**
     Buka aplikasi **Terminal**, salin & jalankan perintah berikut:
     ```bash
     xattr -cr /Applications/WidgetBar.app && open /Applications/WidgetBar.app
     ```
   - **Cara Tanpa Terminal:**
     Klik kanan `WidgetBar.app` → pilih **Open**. Jika masih diblokir, buka **System Settings → Privacy & Security**, scroll ke bawah, lalu klik **Open Anyway**.

4. **Selesai!** Indikator akan langsung muncul di Menu Bar kanan atas. Klik ikonnya untuk membuka dashboard lengkap.

### Mengaktifkan Auto-Start (Otomatis Menyala Saat MacBook Aktif)

- Klik ikon **WidgetBar** di Menu Bar → buka tab **Pengaturan** → aktifkan **Jalankan saat Login**.
- Alternatif: Buka **System Settings → General → Login Items & Extensions** → tambahkan **WidgetBar** ke daftar *Open at Login*.

---

## Build Sendiri dari Source Code (Opsional)

Jika ingin memeriksa kode sumber dan mengompilasinya sendiri:

```bash
git clone <URL-REPO-ANDA>
cd "Widget Bar Mac"
chmod +x build_app.sh
./build_app.sh
open WidgetBar.app
```

## Lisensi

Gratis untuk penggunaan pribadi & open-source.
