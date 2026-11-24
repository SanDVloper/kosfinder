# AGENTS.md — Aturan Kerja Agen AI (KosFinder)

## 1. Konteks Proyek & Dokumen Acuan

**KosFinder** adalah aplikasi Android untuk pencarian informasi kos di sekitar kampus (pencari tanpa login) dan pengelolaan data kos oleh pemilik (dengan login) untuk versi 1.

Sebelum merancang atau mengubah kode, selalu rujuk dokumen acuan berikut:
- `docs/PRD.md` — kebutuhan produk, batasan scope versi 1, NFR, User Stories, dan Acceptance Criteria.
- `docs/ARCHITECTURE.md` — arsitektur aplikasi, struktur direktori/kode, skema database, dan kebijakan RLS.
- `docs/TASKS.md` — daftar task dan ID task pengerjaan.

## 2. Identitas Pengembang (Halaman About)

Halaman **About** pada aplikasi wajib menampilkan NIM dan Nama berikut secara persis:
`2415051019 - I Kadek Santa Buana Gotama`

## 3. Teknologi

- **Framework:** Flutter (target utama Android)
- **State Management:** Provider
- **Backend:** Supabase (Authentication, PostgreSQL Database, Row Level Security)

## 4. Cara Kerja

- Kerjakan **satu task per permintaan**.
- **Jangan mengubah file di luar cakupan task** yang sedang dikerjakan.
- **Rencanakan dulu** sebelum melakukan perubahan besar dan minta persetujuan bila diperlukan.
- **Pilih solusi paling sederhana** yang memenuhi spesifikasi; hindari *over-engineering* dan jangan menambah fitur di luar `docs/PRD.md`.
- **Jangan menambah package atau dependency** baru di `pubspec.yaml` tanpa persetujuan pengguna terlebih dahulu.

## 5. Keamanan

- **Tidak ada API key, secret, atau password di dalam kode**; simpan konfigurasi sensitif di file `.env` (yang diabaikan oleh `.gitignore`).
- **`service_role` key tidak pernah dipakai di aplikasi**; aplikasi klien hanya menggunakan `anon` / publishable key.
- **Hak akses ditegakkan dengan Row Level Security (RLS) di Supabase**, bukan sekadar validasi di sisi UI/aplikasi.

## 6. Aturan Git

- **Satu task satu commit.**
- **Pesan commit wajib menyebut ID task** (contoh: `T01: inisialisasi struktur proyek`).

## 7. Definition of Done (DoD)

Setiap task pengerjaan kode dinyatakan selesai hanya apabila memenuhi seluruh poin berikut:
1. `flutter analyze` bersih (tanpa error maupun warning).
2. `flutter test` lulus seluruhnya.
3. Aplikasi berhasil dijalankan dan diverifikasi di device atau emulator yang tersedia.
4. Laporan akhir secara jelas menyebutkan **apa yang belum diuji** (jika ada).
