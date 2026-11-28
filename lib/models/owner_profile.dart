/// Model profil pemilik kos yang merepresentasikan baris pada tabel `public.profiles`.
class OwnerProfile {
  /// ID unik pemilik (sama dengan `auth.users.id`).
  final String id;

  /// Nama lengkap pemilik kos.
  final String fullName;

  /// Nomor WhatsApp pemilik kos.
  final String whatsapp;

  /// Waktu profil dibuat.
  final DateTime? createdAt;

  /// Membuat instance [OwnerProfile].
  const OwnerProfile({
    required this.id,
    required this.fullName,
    required this.whatsapp,
    this.createdAt,
  });

  /// Mengonversi baris JSON dari Supabase menjadi [OwnerProfile].
  factory OwnerProfile.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['created_at'] as String?;
    return OwnerProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String,
      whatsapp: json['whatsapp'] as String,
      createdAt: rawCreatedAt != null ? DateTime.parse(rawCreatedAt) : null,
    );
  }

  /// Mengonversi profil menjadi payload JSON untuk insert ke tabel `public.profiles`.
  Map<String, dynamic> toInsertJson() {
    return <String, dynamic>{
      'id': id.trim(),
      'full_name': fullName.trim(),
      'whatsapp': whatsapp.trim(),
    };
  }
}
