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
}
