# KosFinder (v0.1.0)

Aplikasi Android untuk pencarian informasi kos di sekitar kampus (tanpa login) dan pengelolaan data kos oleh pemilik (dengan login), dibangun menggunakan **Flutter**, **Provider**, dan **Supabase** (Auth, PostgreSQL, serta Row Level Security).

**Pengembang:** `2415051019 - I Kadek Santa Buana Gotama`

**Dokumen Acuan:**
- [PRD (`docs/PRD.md`)](docs/PRD.md)
- [Arsitektur (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- [Daftar Task (`docs/TASKS.md`)](docs/TASKS.md)
- [Rencana Pengujian (`docs/test-plan.md`)](docs/test-plan.md)

---

## Fitur

### Pencari Kos (Tanpa Login)
- **Daftar Kos Publik:** Kartu teks + badge tanpa gambar yang menampilkan nama kos, area, jenis (`Putra`/`Putri`/`Campur`), harga per bulan (Rupiah), fasilitas, serta jumlah kamar kosong atau label **"Penuh"** saat kamar `0`.
- **Cari, Filter, & Urutkan:** Pencarian area (teks bebas), filter rentang harga per bulan (`Min`–`Maks`), filter jenis kos, checklist fasilitas baku (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir`, `Kasur`, `Lemari`) dengan logika **AND**, dan urutan (`Terbaru`, `Termurah`, `Termahal`).
- **Detail Kos & Kontak:** Informasi lengkap alamat, fasilitas, dan deskripsi opsional, dilengkapi tombol **Hubungi via WhatsApp** (`url_launcher`) dan **Salin Nomor** ke clipboard.
- **Penanganan Kondisi Kosong & Offline:** Empty state saat data/hasil filter kosong dan error state dengan tombol **Coba Lagi** saat perangkat offline.
- **Halaman About:** Menampilkan versi aplikasi dan identitas pengembang.

### Pemilik Kos (Login & RLS)
- **Autentikasi Pemilik:** Daftar akun (nama, nomor WhatsApp, email, password; aktif tanpa verifikasi email) dan masuk dengan validasi form serta penanganan error kredensial/duplikat/offline.
- **Kelola Banyak Kos:** Dashboard `Kelola Kos` menampilkan seluruh kos milik pemilik login, mendukung tambah > 1 kos, ubah data kos (prefill), dan hapus permanen (*hard delete*) dengan dialog konfirmasi (`Batal`/`Hapus`).
- **Kontrol Cepat Ketersediaan Kamar:** Tombol `-` / `+` langsung di kartu pemilik (batas minimum `0`) dengan sinkronisasi otomatis badge **"Penuh"** pada daftar publik.
- **Keamanan Akses (RLS):** Penegakan `auth.uid() = owner_id` di Supabase untuk `INSERT`, `UPDATE`, dan `DELETE`, serta deteksi penolakan otorisasi di klien.

---

## Cara Menjalankan

### Prasyarat Backend (Supabase)
1. Buat proyek Supabase baru, lalu jalankan skema dan kebijakan RLS pada `supabase/migrations/001_init.sql`.
2. Pada dashboard Supabase (`Authentication -> Providers -> Email`), nonaktifkan konfirmasi email (*Confirm email*) agar pemilik baru dapat langsung masuk setelah mendaftar.

### Menjalankan Secara Lokal
1. Pasang dependency Flutter:

```bash
flutter pub get
```

2. **Opsi 1 — Menggunakan `--dart-define` langsung (contoh dengan nilai palsu):**

```bash
flutter run --dart-define=SUPABASE_URL=https://contoh-proyek.supabase.co --dart-define=SUPABASE_ANON_KEY=contoh_anon_key_palsu
```

3. **Opsi 2 — Menggunakan file `.env` lokal (`--dart-define-from-file=.env`):**
   - Buat file `.env` di root proyek (file `.env` diabaikan oleh `.gitignore`) dengan isi:
     ```env
     SUPABASE_URL=https://proyek-anda.supabase.co
     SUPABASE_ANON_KEY=anon_key_proyek_anda
     ```
   - Jalankan aplikasi:

```bash
flutter run --dart-define-from-file=.env
```

### Pengujian & Build APK
1. Jalankan analisis statis dan seluruh unit/widget test:

```bash
flutter analyze
flutter test
```

2. Build APK Android release:

```bash
flutter build apk --release --dart-define-from-file=.env
```

*(Output lokal berada di `build/app/outputs/flutter-apk/app-release.apk` dan diabaikan oleh `.gitignore` sehingga tidak ikut masuk ke repositori Git).*

> **Catatan Keamanan:** Klien hanya menggunakan `anon` / `publishable` key melalui `--dart-define`. Jangan pernah menggunakan `service_role` key atau menyimpan kredensial asli, password, maupun file `.apk` di dalam repositori Git.

---

## Batasan Versi 1

Sesuai `docs/PRD.md`, fitur berikut berada **di luar scope** versi 1:
- Upload foto kos maupun tautan gambar eksternal.
- Peta interaktif atau pelacakan lokasi GPS.
- Pembayaran online, chat dalam aplikasi, ulasan/rating, dan rekomendasi berbasis AI.
- Peran Admin, verifikasi identitas pemilik, serta alur verifikasi email saat pendaftaran.
- Fitur simpan/favorit kos dan halaman perbandingan kos berdampingan.
- Arsip (*soft delete*), Lupa Password, dan Edit Profil/Kontak akun.
- Periode harga sewa selain bulanan dan input fasilitas bebas di luar daftar fasilitas baku.
