# PRD — KosFinder (Versi 1)

**Platform:** Android (Flutter) | **Backend:** Supabase | **Sumber:** `docs/input/ide.md` & klarifikasi pemilik produk

## 1. Masalah dan Tujuan Terukur

- **Masalah:** Info kos sekitar kampus tersebar di media sosial, grup WA, dan mulut ke mulut sehingga pencari sulit membandingkan harga/fasilitas dan pemilik kesulitan memperbarui ketersediaan kamar.
- **Tujuan Terukur:**
  1. Pencari menemukan, menyaring, dan membuka detail kos tanpa login dalam **≤ 3 langkah (≤ 30 detik)**.
  2. Pemilik menambah kos atau memperbarui jumlah kamar kosong dalam **≤ 1 menit** dan langsung tampil di daftar publik.
  3. **100%** operasi ubah/hapus kos hanya berhasil untuk pemilik sah (`auth.uid() = owner_id` via RLS Supabase).

## 2. Pengguna

- **Pencari Kos** (mahasiswa/masyarakat): akses publik tanpa login untuk mencari, menyaring, mengurutkan, melihat detail kos, serta menghubungi pemilik via WhatsApp/salin nomor.
- **Pemilik Kos:** pengguna login (daftar bebas email & password; wajib nama & nomor WA) yang mengelola 1 atau lebih kos miliknya. *(Hanya 2 peran, tanpa Admin).*

## 3. Scope Versi 1

- **Masuk (In-Scope):**
  - Aplikasi Android (Flutter) terhubung ke Supabase (Auth, Database, RLS).
  - **Pencari (tanpa login):** daftar kos berbentuk kartu teks + ikon/badge tanpa gambar; cari area (teks bebas); filter harga per bulan, jenis (`Putra`/`Putri`/`Campur`), dan fasilitas baku (checklist, logika **AND**); urutkan (`Termurah`/`Termahal`/`Terbaru`); detail kos (wajib: nama, area, alamat, harga/bulan, jenis, kamar kosong `0, 1, 2...` berlabel **"Penuh"** saat `0`, fasilitas, kontak; opsional: deskripsi); tombol **buka WhatsApp** dan **salin nomor**.
  - **Pemilik (login):** daftar (email + password tanpa verifikasi email; wajib nama & nomor WA), masuk, kelola banyak kos milik sendiri (tambah, ubah data/kamar, hapus permanen/*hard delete* dengan konfirmasi).
  - Validasi form (harga `> 0`, kamar `>= 0`, nomor WA valid) serta penanganan data kosong dan offline/gagal koneksi.
- **TIDAK Masuk (Out-of-Scope):**
  - Pembayaran online, chat dalam aplikasi, ulasan/rating, rekomendasi AI, verifikasi identitas pemilik, upload foto maupun URL gambar eksternal, peta/GPS.
  - Peran Admin, fitur simpan/favorit kos, halaman bandingkan berdampingan, arsip (*soft delete*), Lupa Password, Edit Profil/Kontak akun, verifikasi email daftar, periode harga selain bulanan, dan fasilitas bebas.

## 4. Non-Functional Requirements (NFR)

- **Keamanan:** RLS Supabase membatasi `INSERT`/`UPDATE`/`DELETE` hanya untuk `auth.uid() = owner_id`; ubah/hapus kos milik orang lain wajib ditolak (0 baris berubah / HTTP `403`). Kredensial Supabase disimpan di `.env` (diabaikan Git); password dienkripsi Supabase Auth.
- **Keandalan:** Saat offline atau server gagal, aplikasi tidak *crash*, menampilkan pesan gangguan koneksi + tombol coba lagi, dan menjaga isian form yang belum tersimpan.
- **Kemudahan Pakai:** Alur utama pencari dan pemilik selesai dalam ≤ 3 layar; error validasi tampil pada kolom terkait; hapus data wajib dialog konfirmasi.
- **Performa:** Muat awal dan cari/filter/urutkan untuk ≤ 100 kos selesai dalam **≤ 2 detik** di jaringan 4G/Wi-Fi standar, dengan indikator *loading* bila > 300 ms.
- **Privasi:** Pencari tidak menyerahkan data pribadi. UI publik hanya menampilkan info dan kontak kos; email login pemilik dan token sesi tidak diekspos.

## 5. User Stories

- **US01:** Sebagai pencari kos, saya ingin melihat daftar kos dan membuka detailnya tanpa login, agar cepat mengetahui harga, alamat, jenis, fasilitas, dan ketersediaan kamar.
- **US02:** Sebagai pencari kos, saya ingin mencari area, menyaring harga, jenis kos, dan fasilitas baku, serta mengurutkan hasil, agar mudah membandingkan pilihan.
- **US03:** Sebagai pencari kos, saya ingin membuka WhatsApp atau menyalin kontak pemilik dari detail kos, agar langsung bisa menanyakan kamar.
- **US04:** Sebagai pemilik kos, saya ingin mendaftar dan masuk dengan email dan password, agar dapat mengelola kos milik saya sendiri.
- **US05:** Sebagai pemilik kos, saya ingin menambah kos baru lengkap dengan harga/bulan, jenis, fasilitas baku, dan jumlah kamar kosong, agar kos saya ditemukan pencari.
- **US06:** Sebagai pemilik kos, saya ingin mengubah data dan jumlah kamar kosong pada kos milik sendiri, agar info selalu mutakhir dan aman dari pihak lain.
- **US07:** Sebagai pemilik kos, saya ingin menghapus permanen kos milik sendiri dengan konfirmasi, agar kos nonaktif hilang dari daftar publik.

## 6. Acceptance Criteria

- **US01-AC1:** *Given* pencari belum login dan ada data kos di Supabase, *When* membuka aplikasi, *Then* daftar kos tampil tanpa foto (nama, area, jenis, harga/bulan, jumlah kamar atau `"Penuh"` bila `0`) dan tap kartu membuka detail lengkap.
- **US01-AC2:** *Given* data kos di database kosong, *When* pencari membuka daftar kos, *Then* tampil pesan kosong (*empty state*) yang jelas tanpa error.
- **US01-AC3:** *Given* perangkat offline atau koneksi Supabase gagal, *When* pencari memuat daftar kos, *Then* aplikasi tidak *crash* dan menampilkan pesan gagal koneksi + tombol coba lagi.
- **US02-AC1:** *Given* pencari di daftar kos, *When* mengisi area (teks bebas), rentang harga/bulan, jenis (`Putra`/`Putri`/`Campur`), ≥ 2 fasilitas baku, dan urutan (`Termurah`/`Termahal`/`Terbaru`), *Then* tampil hanya kos yang cocok dan memiliki **semua** fasilitas terpilih (AND) sesuai urutan.
- **US02-AC2:** *Given* kombinasi area dan filter tidak cocok dengan kos mana pun, *When* diterapkan, *Then* tampil pesan tidak ada hasil + saran ubah filter.
- **US03-AC1:** *Given* pencari di detail kos dan WhatsApp terpasang, *When* tekan buka WhatsApp, *Then* WhatsApp terbuka ke nomor kontak kos tersebut.
- **US03-AC2:** *Given* pencari di detail kos, *When* tekan salin nomor (atau buka WA saat WhatsApp tidak terpasang), *Then* nomor tersalin ke clipboard dengan notifikasi konfirmasi (atau tampil panduan salin).
- **US04-AC1:** *Given* calon pemilik mengisi nama, nomor WA valid, email baru, dan password valid, *When* tekan Daftar, *Then* akun aktif tanpa verifikasi email dan masuk ke halaman kelola kos miliknya.
- **US04-AC2:** *Given* email sudah terdaftar, kredensial masuk salah, atau perangkat offline, *When* tekan Daftar/Masuk, *Then* akses ditolak dengan pesan error sesuai penyebab.
- **US05-AC1:** *Given* pemilik login dan mengisi semua kolom wajib (nama, area, alamat, harga `> 0`, jenis, kamar `>= 0`, fasilitas baku, kontak WA valid), *When* tekan Simpan, *Then* kos tersimpan dengan `owner_id` pemilik (mendukung > 1 kos) dan tampil di daftar pemilik serta publik.
- **US05-AC2:** *Given* kolom wajib kosong, harga `<= 0`, kamar `< 0`, atau nomor WA tidak valid, *When* tekan Simpan, *Then* simpan ditolak dan pesan error tampil di kolom terkait.
- **US05-AC3:** *Given* perangkat offline saat menyimpan kos baru, *When* tekan Simpan, *Then* tampil pesan gagal koneksi dan isian form tidak hilang.
- **US06-AC1:** *Given* pemilik mengubah kos miliknya, *When* mengganti harga atau jumlah kamar menjadi `0` lalu simpan, *Then* data di Supabase diperbarui dan daftar publik tetap menampilkan kos berlabel `"Penuh"`.
- **US06-AC2:** *Given* pemilik mengisi harga `<= 0` atau kamar `< 0` saat ubah, *When* tekan Simpan, *Then* simpan ditolak dengan pesan validasi.
- **US06-AC3:** *Given* Pemilik A login dan mencoba mengubah kos milik Pemilik B (termasuk lewat API langsung ke Supabase), *When* `UPDATE` dikirim, *Then* RLS menolak operasi (0 baris berubah / error otorisasi), data Pemilik B utuh, dan pesan akses ditolak tampil.
- **US07-AC1:** *Given* pemilik memilih Hapus pada kos miliknya dan menekan konfirmasi, *When* diproses, *Then* kos dihapus permanen (*hard delete*) dari Supabase dan hilang dari daftar pemilik serta publik.
- **US07-AC2:** *Given* dialog konfirmasi hapus tampil, *When* pemilik memilih Batal, *Then* dialog tertutup dan kos tetap ada.
- **US07-AC3:** *Given* Pemilik A login dan mencoba menghapus kos milik Pemilik B lewat API langsung ke Supabase, *When* `DELETE` dikirim, *Then* RLS menolak operasi dan data Pemilik B tetap ada.

## 7. Pertanyaan Terbuka (Hal yang Masih Ambigu)

1. **Daftar final fasilitas baku:** Cukup 6 item (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir`, `Kasur`, `Lemari`) atau ada tambahan (mis. `Dapur` / `Listrik Termasuk`)?
2. **Kontak per kos:** Apakah kontak kos otomatis terisi dari nomor WA profil (boleh diganti bila penjaga berbeda) atau terkunci ke nomor WA profil pemilik?
3. **Aturan validasi pasti:** Format nomor WA yang diterima (mis. awalan `08`/`+62`, 10–15 digit) dan minimal karakter password (default Supabase 6 karakter atau 8 karakter)?
4. **Bentuk filter harga:** Input rentang bebas (`Min`–`Maks`) atau pilihan rentang tetap (*preset*)?
5. **Urutan bawaan & Logout pemilik:** Urutan awal daftar kos memakai `Terbaru` atau `Termurah`? Apakah tombol **Keluar (Logout)** pemilik perlu masuk versi 1?
6. **Filter status penuh:** Perlu opsi menyembunyikan kos berstatus `"Penuh"` pada filter atau selalu ikut tampil?
