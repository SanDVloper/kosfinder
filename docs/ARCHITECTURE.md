# Arsitektur — KosFinder (Versi 1)

**Stack:** Flutter (Android), Provider, Supabase | **Acuan:** `docs/PRD.md` & `AGENTS.md`

## 1. Komponen Aplikasi (`Screen -> Provider -> Repository -> Supabase`)

Aliran data bersifat satu arah: **Screen (UI)** memanggil **Provider (`ChangeNotifier`)**, Provider mengelola state lalu memanggil **Repository** untuk berinteraksi dengan **Supabase (Auth & PostgreSQL + RLS)**.

| Lapisan | Komponen | Tugas Utama | Story |
| --- | --- | --- | --- |
| **Core & Model** | `AppConfig` (`lib/core/`) | Membaca `SUPABASE_URL` & `SUPABASE_ANON_KEY` via `String.fromEnvironment`. | US01–US07 |
| | `Validators & Constants` | Validasi form (harga `> 0`, kamar `>= 0`, format WA) & daftar fasilitas baku. | US02, US04–US06 |
| | `KosModel` (`lib/models/`) | Representasi data kos & konversi JSON Supabase (`pricePerMonth`: `int`). | US01–US03, US05–US07 |
| | `OwnerProfile` (`lib/models/`) | Model profil pemilik (`id`, `fullName`, `whatsapp`). | US04, US05 |
| **Repository** | `KosRepository` (`lib/repositories/`) | Query daftar/cari/filter/urutkan kos publik, query kos pemilik, serta `insert`/`update`/`delete` + deteksi penolakan RLS (0 baris terdampak). | US01, US02, US05–US07 |
| | `AuthRepository` | Pembungkus `SupabaseAuth` untuk daftar (+ simpan ke `profiles`), masuk, dan baca sesi aktif. | US04–US07 |
| **Provider** | `KosListProvider` (`lib/providers/`) | State daftar publik (loading/error/empty), cari area, filter harga/jenis/fasilitas (AND), dan urutan. | US01, US02 |
| | `AuthProvider` | State sesi pemilik aktif serta loading/error daftar dan masuk. | US04 |
| | `OwnerKosProvider` | State daftar kos milik pemilik dan aksi tambah, ubah, hapus permanen. | US05–US07 |
| **Screen** | `KosListScreen` (`lib/screens/`) | Daftar kos tanpa login & tanpa gambar, cari area, filter, urutkan, badge `"Penuh"`, empty/error state + coba lagi. | US01, US02 |
| | `KosDetailScreen` | Detail kos lengkap + tombol buka WhatsApp & salin nomor. | US01, US03 |
| | `OwnerAuthScreen` | Form Masuk & Daftar pemilik (email, password; nama & WA saat daftar). | US04 |
| | `OwnerDashboardScreen` | Daftar kos milik pemilik login, tombol tambah, ubah, & hapus (dengan dialog konfirmasi). | US05–US07 |
| | `KosFormScreen` | Form Tambah/Ubah kos dengan validasi & penjagaan input saat offline. | US05, US06 |
| | `AboutScreen` | Info aplikasi & identitas `2415051019 - I Kadek Santa Buana Gotama`. | AGENTS.md |
| **Backend** | `Supabase Auth` & `PostgreSQL` | Autentikasi email/password (tanpa verifikasi email) dan penyimpanan tabel `profiles` & `kos` dengan RLS. | US01, US02, US04–US07 |

## 2. Daftar Layar dan Alur Navigasi

Navigasi memakai `Navigator` bawaan Flutter (`MaterialPageRoute`) tanpa package router tambahan:
- **Alur Pencari (tanpa login, ≤ 3 langkah):** `KosListScreen` (layar awal) → tap kartu ke `KosDetailScreen` → tombol buka WhatsApp eksternal / salin nomor ke clipboard; dari `KosListScreen` juga dapat membuka `AboutScreen`.
- **Alur Pemilik (login):** `KosListScreen` → tombol **Pemilik**: jika belum login menuju `OwnerAuthScreen` (Masuk/Daftar) → berhasil masuk menuju `OwnerDashboardScreen` (jika sesi masih aktif, langsung ke `OwnerDashboardScreen`). Dari `OwnerDashboardScreen` → `KosFormScreen` (mode Tambah atau Ubah) atau Dialog Konfirmasi Hapus (*hard delete*).

## 3. Rencana Database & Aturan Akses (RLS)

Skema didefinisikan pada `supabase/migrations/001_init.sql`.
- **Tabel `public.profiles`** *(Story: US04)* — relasi 1-to-1 ke `auth.users.id` (`ON DELETE CASCADE`):
  `id` (`uuid` PK FK), `full_name` (`text` NOT NULL), `whatsapp` (`text` NOT NULL), `created_at` (`timestamptz`).
- **Tabel `public.kos`** *(Story: US01–US03, US05–US07)* — relasi many-to-1 `owner_id` → `auth.users.id` (`ON DELETE CASCADE`, 1 pemilik bisa memiliki banyak kos):
  `id` (`uuid` PK), `owner_id` (`uuid` NOT NULL FK), `name` (`text` NOT NULL), `area` (`text` NOT NULL), `address` (`text` NOT NULL), `price_per_month` (`integer` NOT NULL `> 0`), `gender_type` (`text` NOT NULL `'Putra'|'Putri'|'Campur'`), `available_rooms` (`integer` NOT NULL DEFAULT `0` `>= 0`), `facilities` (`text[]` NOT NULL DEFAULT `'{}'`, mendukung filter AND via `@>`), `contact_whatsapp` (`text` NOT NULL), `description` (`text` nullable), `created_at` (`timestamptz`), `updated_at` (`timestamptz`).

**Aturan Akses (Row Level Security aktif di semua tabel):**

| Tabel | Lihat (`SELECT`) | Tambah (`INSERT`) | Ubah (`UPDATE`) | Hapus (`DELETE`) |
| --- | --- | --- | --- | --- |
| `profiles` | Pemilik sendiri (`auth.uid() = id`) | Pemilik sendiri (`auth.uid() = id`) | Ditolak (di luar scope v1) | Ditolak (di luar scope v1) |
| `kos` | Semua pengguna (`anon` & `authenticated`) | `authenticated` jika `auth.uid() = owner_id` | `authenticated` jika `auth.uid() = owner_id` | `authenticated` jika `auth.uid() = owner_id` |

## 4. Konfigurasi Aplikasi (`--dart-define`)

- `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dibaca lewat `const String.fromEnvironment(...)` pada `AppConfig`, tidak pernah di-*hardcode* di kode Dart.
- Kredensial lokal disimpan di file `.env` (sudah diabaikan `.gitignore`) dan disuntikkan saat build/run via `--dart-define-from-file=.env` (atau `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`).
- `service_role` key dilarang digunakan di aplikasi klien maupun disimpan di `.env` klien.

## 5. Cara Rilis (Build APK & GitHub Release)

1. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
2. Build APK release: `flutter build apk --release --dart-define-from-file=.env` (hasil: `build/app/outputs/flutter-apk/app-release.apk`).
3. Buat tag rilis `git tag v1.0.0 && git push origin v1.0.0`, lalu buat **GitHub Release** pada `SanDVloper/kosfinder`, tulis catatan rilis, unggah `app-release.apk`, dan publikasikan.

## 6. Package yang Dibutuhkan

*(Belum ditambahkan ke `pubspec.yaml`; penambahan mengikuti persetujuan pengguna sesuai `AGENTS.md`).*

| Package | Alasan Pemakaian | Story |
| --- | --- | --- |
| `supabase_flutter` | Autentikasi pemilik, query database PostgreSQL, dan penegakan sesi RLS Supabase. | US01, US02, US04–US07 |
| `provider` | State management (`ChangeNotifier`) yang menghubungkan Screen dan Repository. | US01, US02, US04–US07 |
| `url_launcher` | Membuka aplikasi WhatsApp eksternal (`https://wa.me/...`) dari halaman detail kos. | US03 |

*Salin nomor (`Clipboard`), navigasi (`Navigator`), format harga Rupiah, dan pembacaan `--dart-define` memakai fitur bawaan Flutter/Dart tanpa package tambahan.*
