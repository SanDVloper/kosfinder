# KosFinder

Aplikasi Android untuk pencarian informasi kos di sekitar kampus (tanpa login) dan pengelolaan data kos oleh pemilik (dengan login), dibangun menggunakan Flutter, Provider, dan Supabase.

## Cara menjalankan

1. Pastikan dependency sudah terpasang:

```bash
flutter pub get
```

2. **Opsi 1 — Langsung menggunakan `--dart-define` (contoh dengan nilai palsu):**

```bash
flutter run --dart-define=SUPABASE_URL=https://contoh-proyek.supabase.co --dart-define=SUPABASE_ANON_KEY=contoh_anon_key_palsu
```

3. **Opsi 2 — Menggunakan file `.env` lokal (`--dart-define-from-file=.env`):**
   - Salin `.env.example` menjadi `.env`, lalu isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dengan kredensial asli proyek Supabase Anda (file `.env` diabaikan oleh `.gitignore`).
   - Jalankan aplikasi:

```bash
flutter run --dart-define-from-file=.env
```

4. **Build APK Release (contoh dengan nilai palsu):**

```bash
flutter build apk --release --dart-define=SUPABASE_URL=https://contoh-proyek.supabase.co --dart-define=SUPABASE_ANON_KEY=contoh_anon_key_palsu
```

*(Atau gunakan `flutter build apk --release --dart-define-from-file=.env`).*

> **Catatan Keamanan:** Selalu gunakan `anon` / `publishable` key. Jangan pernah memakai `service_role` key atau menulis kredensial asli di dalam kode maupun repositori Git.
