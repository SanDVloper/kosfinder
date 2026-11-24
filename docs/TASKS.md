# Daftar Task — KosFinder (Versi 1)

**Acuan:** `docs/PRD.md`, `docs/ARCHITECTURE.md`, dan `AGENTS.md`.
**Aturan Pengerjaan:** Kerjakan satu task per permintaan (`1 task = 1 commit` dengan ID task pada pesan commit). Setiap task memenuhi DoD (`flutter analyze` bersih, `flutter test` lulus, dijalankan di device/emulator, serta melaporkan bagian yang belum diuji). Penambahan package pada `T01` memerlukan persetujuan pengguna terlebih dahulu.

## Slice 1 — Daftar dan Detail Kos

*Target runnable:* Aplikasi berjalan di device/emulator menampilkan daftar kos publik dari Supabase tanpa login, halaman detail + tombol WhatsApp/Salin nomor, serta halaman About.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| `T01` | Setup konfigurasi `--dart-define`, template `.env.example`, dependency (`supabase_flutter`, `provider`, `url_launcher` setelah disetujui), dan inisialisasi Supabase | `US01`–`US07` (NFR Keamanan) | `pubspec.yaml`, `.env.example`, `lib/core/app_config.dart`, `lib/main.dart`, `test/app_config_test.dart` | `flutter analyze`, `flutter test`, jalankan `flutter run --dart-define-from-file=.env` tanpa error inisialisasi | `TODO` |
| `T02` | Buat `KosModel`, helper format Rupiah & konstanta fasilitas baku di `Validators`, serta `KosRepository.fetchPublicKos()` | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`) | `lib/models/kos_model.dart`, `lib/core/validators.dart`, `lib/repositories/kos_repository.dart`, `test/kos_model_test.dart` | Unit test parsing JSON `KosModel` & format Rupiah (`flutter test`), `flutter analyze` bersih | `TODO` |
| `T03` | Buat `KosListProvider` dan `KosListScreen` (kartu tanpa foto, label `"Penuh"` saat kamar `0`, empty state, error state + tombol coba lagi) | `US01` (`US01-AC1`, `US01-AC2`, `US01-AC3`) | `lib/providers/kos_list_provider.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/kos_list_screen_test.dart` | Widget test state data/kosong/error + jalankan di device dengan data Supabase dan mode offline | `TODO` |
| `T04` | Buat `KosDetailScreen` (detail lengkap kos, tombol buka WhatsApp via `url_launcher`, dan tombol salin nomor ke clipboard) | `US01` (`US01-AC1`), `US03` (`US03-AC1`, `US03-AC2`) | `lib/screens/kos_detail_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/kos_detail_screen_test.dart` | Widget test detail & salin nomor + uji tap kartu, buka WA, dan salin nomor di device | `TODO` |
| `T05` | Buat `AboutScreen` menampilkan `2415051019 - I Kadek Santa Buana Gotama` dan tautkan dari `KosListScreen` | `AGENTS.md` (Halaman About) | `lib/screens/about_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/about_screen_test.dart` | Widget test memastikan teks NIM & Nama tampil persis + verifikasi navigasi di device | `TODO` |

## Slice 2 — Pencarian dan Filter

*Target runnable:* Aplikasi berjalan untuk mencari kos berdasarkan area, menyaring harga/jenis/fasilitas (logika AND), mengurutkan daftar, dan menampilkan pesan saat hasil kosong.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| `T06` | Tambahkan parameter cari area (`ilike`), filter harga (`gte`/`lte`), jenis (`eq`), fasilitas AND (`contains`), dan urutan di `KosRepository` & `KosListProvider` | `US02` (`US02-AC1`, `US02-AC2`) | `lib/repositories/kos_repository.dart`, `lib/providers/kos_list_provider.dart`, `test/kos_list_provider_test.dart` | Unit test logika state pencarian, filter AND, dan urutan (`flutter test`), `flutter analyze` bersih | `TODO` |
| `T07` | Tambahkan UI search bar area, panel filter (harga/bulan, jenis `Putra`/`Putri`/`Campur`, checklist fasilitas baku), urutan (`Termurah`/`Termahal`/`Terbaru`), dan empty state filter di `KosListScreen` | `US02` (`US02-AC1`, `US02-AC2`) | `lib/screens/kos_list_screen.dart`, `test/kos_filter_ui_test.dart` | Widget test UI filter/empty state + uji di device dengan ≥ 2 fasilitas (AND), urutan harga, dan filter tanpa hasil | `TODO` |

## Slice 3 — Login Pemilik

*Target runnable:* Aplikasi berjalan sehingga pemilik dapat mendaftar (tanpa verifikasi email), masuk, melihat pesan error bila gagal/offline, dan mengakses halaman pemilik.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| `T08` | Buat `OwnerProfile`, `AuthRepository` (`signUp` + insert `profiles`, `signInWithPassword`, baca sesi), dan validasi form daftar/masuk di `Validators` | `US04` (`US04-AC1`, `US04-AC2`) | `lib/models/owner_profile.dart`, `lib/repositories/auth_repository.dart`, `lib/core/validators.dart`, `test/validators_test.dart` | Unit test validasi nama, WA, email, password (`flutter test`), `flutter analyze` bersih | `TODO` |
| `T09` | Buat `AuthProvider`, `OwnerAuthScreen` (tab Masuk & Daftar), kerangka awal `OwnerDashboardScreen`, dan tombol "Pemilik" di `KosListScreen` | `US04` (`US04-AC1`, `US04-AC2`) | `lib/providers/auth_provider.dart`, `lib/screens/owner_auth_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/owner_auth_screen_test.dart` | Widget test form auth + uji di device: daftar langsung masuk tanpa verifikasi email, login salah/duplikat/offline tampil error spesifik | `TODO` |

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri

*Target runnable:* Aplikasi berjalan untuk mengelola kos milik pemilik login secara penuh (lihat daftar sendiri, tambah > 1 kos, ubah, hapus permanen dengan konfirmasi) dengan validasi ketat dan penegakan RLS.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| `T10` | Tambahkan `fetchOwnerKos`, `createKos`, `updateKos`, `deleteKos` (deteksi 0 baris terdampak untuk penolakan RLS) di `KosRepository` & `OwnerKosProvider` | `US05` (`US05-AC1`, `US05-AC3`), `US06` (`US06-AC1`, `US06-AC3`), `US07` (`US07-AC1`, `US07-AC3`) | `lib/repositories/kos_repository.dart`, `lib/providers/owner_kos_provider.dart`, `lib/main.dart`, `test/owner_kos_provider_test.dart` | Unit test CRUD & error 0 baris (tolak RLS) (`flutter test`), `flutter analyze` bersih | `TODO` |
| `T11` | Lengkapi `OwnerDashboardScreen` menampilkan daftar kos milik pemilik login (mendukung > 1 kos), empty/error state, dan navigasi ke tambah/ubah | `US05` (`US05-AC1`), `US06` (`US06-AC1`), `US07` (`US07-AC1`) | `lib/screens/owner_dashboard_screen.dart`, `test/owner_dashboard_screen_test.dart` | Widget test dashboard pemilik + uji di device memastikan hanya kos milik akun login yang muncul | `TODO` |
| `T12` | Buat `KosFormScreen` mode Tambah kos (semua kolom wajib + deskripsi opsional, validasi harga `> 0`, kamar `>= 0`, nomor WA, jaga input saat offline) | `US05` (`US05-AC1`, `US05-AC2`, `US05-AC3`) | `lib/screens/kos_form_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `lib/core/validators.dart`, `test/kos_form_screen_test.dart` | Widget test validasi + uji di device: tambah > 1 kos tampil di publik, uji simpan offline isian tetap utuh | `TODO` |
| `T13` | Aktifkan mode Ubah kos pada `KosFormScreen` (prefill data kos, validasi ubah, tampilkan pesan akses ditolak bila RLS menolak) | `US06` (`US06-AC1`, `US06-AC2`, `US06-AC3`) | `lib/screens/kos_form_screen.dart`, `lib/screens/owner_dashboard_screen.dart`, `test/kos_edit_test.dart` | Widget test mode ubah + uji di device ubah kos sendiri & uji API langsung Pemilik A mengubah kos Pemilik B ditolak RLS (0 baris) | `TODO` |
| `T14` | Tambahkan aksi Hapus permanen (*hard delete*) dengan dialog konfirmasi (Batal/Hapus) di `OwnerDashboardScreen` dan sinkronisasi daftar publik | `US07` (`US07-AC1`, `US07-AC2`, `US07-AC3`) | `lib/screens/owner_dashboard_screen.dart`, `test/kos_delete_test.dart` | Widget test dialog Batal & Hapus + uji di device hapus kos hilang dari publik & uji API Pemilik A hapus kos Pemilik B ditolak RLS | `TODO` |

## Slice 5 (Bonus) — Ketersediaan Kamar

*Target runnable:* Aplikasi berjalan dengan pembaruan cepat jumlah kamar kosong langsung dari dashboard pemilik dan sinkronisasi otomatis label `"Penuh"` saat kamar `0` pada daftar publik.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
| --- | --- | --- | --- | --- | --- |
| `T15` | Tambahkan aksi pembaruan cepat jumlah kamar (`updateAvailableRooms`, tolak `< 0` & deteksi penolakan RLS) di `KosRepository` & `OwnerKosProvider` | `US06` (`US06-AC1`, `US06-AC2`, `US06-AC3`) | `lib/repositories/kos_repository.dart`, `lib/providers/owner_kos_provider.dart`, `test/room_availability_test.dart` | Unit test update kamar `>= 0`, tolak `< 0`, dan deteksi penolakan RLS (`flutter test`) | `TODO` |
| `T16` | Tambahkan kontrol cepat ubah kamar (`-` / `+`, batas minimum `0`) pada kartu di `OwnerDashboardScreen` dan sinkronisasi otomatis label `"Penuh"` di `KosListScreen` | `US01` (`US01-AC1`), `US06` (`US06-AC1`, `US06-AC2`) | `lib/screens/owner_dashboard_screen.dart`, `lib/screens/kos_list_screen.dart`, `test/room_availability_ui_test.dart` | Widget test kontrol kamar & badge `"Penuh"` + uji di device ubah kamar ke `0` lalu cek daftar publik tampil `"Penuh"` | `TODO` |
