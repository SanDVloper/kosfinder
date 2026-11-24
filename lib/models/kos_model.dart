/// Model data kos yang merepresentasikan baris pada tabel `public.kos`.
class KosModel {
  /// ID unik kos.
  final String id;

  /// ID pemilik kos (`auth.users.id`).
  final String ownerId;

  /// Nama kos.
  final String name;

  /// Area lokasi kos (teks bebas).
  final String area;

  /// Alamat lengkap kos.
  final String address;

  /// Harga sewa per bulan dalam Rupiah (bilangan bulat).
  final int pricePerMonth;

  /// Jenis kos (`Putra`, `Putri`, atau `Campur`).
  final String genderType;

  /// Jumlah kamar kosong (`0` berarti penuh).
  final int availableRooms;

  /// Daftar fasilitas baku kos.
  final List<String> facilities;

  /// Nomor WhatsApp kontak kos.
  final String contactWhatsapp;

  /// Deskripsi tambahan kos (opsional).
  final String? description;

  /// Waktu data kos dibuat.
  final DateTime createdAt;

  /// Waktu data kos terakhir diperbarui.
  final DateTime updatedAt;

  /// Membuat instance [KosModel].
  const KosModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.area,
    required this.address,
    required this.pricePerMonth,
    required this.genderType,
    required this.availableRooms,
    required this.facilities,
    required this.contactWhatsapp,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Bernilai `true` apabila tidak ada kamar kosong yang tersedia (`availableRooms <= 0`).
  bool get isFull => availableRooms <= 0;

  /// Mengonversi baris JSON dari Supabase menjadi [KosModel].
  factory KosModel.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final parsedFacilities = rawFacilities is List
        ? List<String>.unmodifiable(
            rawFacilities.map((item) => item.toString()),
          )
        : const <String>[];

    final createdAt = DateTime.parse(json['created_at'] as String);
    final rawUpdatedAt = json['updated_at'] as String?;
    final updatedAt = rawUpdatedAt != null
        ? DateTime.parse(rawUpdatedAt)
        : createdAt;

    return KosModel(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String,
      pricePerMonth: (json['price_per_month'] as num).toInt(),
      genderType: json['gender_type'] as String,
      availableRooms: (json['available_rooms'] as num?)?.toInt() ?? 0,
      facilities: parsedFacilities,
      contactWhatsapp: json['contact_whatsapp'] as String,
      description: _normalizeDescription(json['description'] as String?),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// Mengonversi model menjadi payload JSON untuk operasi insert/update di Supabase.
  Map<String, dynamic> toWriteJson() {
    return <String, dynamic>{
      'owner_id': ownerId.trim(),
      'name': name.trim(),
      'area': area.trim(),
      'address': address.trim(),
      'price_per_month': pricePerMonth,
      'gender_type': genderType.trim(),
      'available_rooms': availableRooms,
      'facilities': List<String>.from(facilities),
      'contact_whatsapp': contactWhatsapp.trim(),
      'description': _normalizeDescription(description),
    };
  }

  static String? _normalizeDescription(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
