/// Konstanta baku dan fungsi pembantu format serta validasi untuk KosFinder.
class Validators {
  Validators._();

  /// Daftar fasilitas baku versi 1 untuk checklist tambah/ubah & filter AND.
  static const List<String> standardFacilities = <String>[
    'WiFi',
    'AC',
    'Kamar Mandi Dalam',
    'Parkir',
    'Kasur',
    'Lemari',
  ];

  /// Pilihan jenis kos yang diizinkan pada versi 1.
  static const List<String> genderTypes = <String>[
    'Putra',
    'Putri',
    'Campur',
  ];

  /// Memformat bilangan bulat [amount] menjadi teks mata uang Rupiah (contoh: `Rp 550.000`).
  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final prefix = isNegative ? '-Rp ' : 'Rp ';
    return '$prefix${buffer.toString()}';
  }

  /// Memvalidasi nama lengkap pemilik kos.
  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi.';
    }
    if (trimmed.length < 2) {
      return 'Nama minimal 2 karakter.';
    }
    return null;
  }

  /// Memvalidasi nomor WhatsApp (awalan `08` atau `+62`/`62`, 10–15 digit).
  static String? validateWhatsapp(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return 'Nomor WhatsApp wajib diisi.';
    }

    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (!RegExp(r'^\+?[0-9]+$').hasMatch(cleaned)) {
      return 'Nomor WhatsApp hanya boleh berisi angka.';
    }

    if (cleaned.startsWith('+') && !cleaned.startsWith('+62')) {
      return 'Nomor WhatsApp harus diawali 08 atau +62.';
    }

    final digits = cleaned.startsWith('+') ? cleaned.substring(1) : cleaned;
    if (!digits.startsWith('08') && !digits.startsWith('62')) {
      return 'Nomor WhatsApp harus diawali 08 atau +62.';
    }

    if (digits.length < 10 || digits.length > 15) {
      return 'Nomor WhatsApp harus 10–15 digit.';
    }

    return null;
  }

  /// Memvalidasi alamat email pemilik kos.
  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  /// Memvalidasi password pemilik kos (minimal [minLength] karakter).
  static String? validatePassword(String? value, {int minLength = 6}) {
    final password = value ?? '';
    if (password.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (password.length < minLength) {
      return 'Password minimal $minLength karakter.';
    }
    return null;
  }
}
