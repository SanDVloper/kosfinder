import 'package:flutter/material.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:provider/provider.dart';

/// Form penambahan maupun pengubahan data kos oleh pemilik yang telah login.
class KosFormScreen extends StatefulWidget {
  /// Nomor WhatsApp awal (misalnya dari profil pemilik) untuk mode tambah kos.
  final String? initialWhatsapp;

  /// Data kos yang akan diubah; jika `null` maka form berjalan pada mode tambah.
  final KosModel? existingKos;

  /// Membuat [KosFormScreen].
  const KosFormScreen({
    super.key,
    this.initialWhatsapp,
    this.existingKos,
  });

  /// Bernilai `true` apabila layar dibuka untuk mengubah kos yang sudah ada.
  bool get isEditMode => existingKos != null;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _addressController;
  late final TextEditingController _priceController;
  late final TextEditingController _roomsController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _descriptionController;

  String? _selectedGender;
  final Set<String> _selectedFacilities = <String>{};

  @override
  void initState() {
    super.initState();
    final kos = widget.existingKos;
    _nameController = TextEditingController(text: kos?.name ?? '');
    _areaController = TextEditingController(text: kos?.area ?? '');
    _addressController = TextEditingController(text: kos?.address ?? '');
    _priceController = TextEditingController(
      text: kos != null ? kos.pricePerMonth.toString() : '',
    );
    _roomsController = TextEditingController(
      text: kos != null ? kos.availableRooms.toString() : '',
    );
    _whatsappController = TextEditingController(
      text: kos?.contactWhatsapp ?? widget.initialWhatsapp ?? '',
    );
    _descriptionController = TextEditingController(
      text: kos?.description ?? '',
    );

    if (kos != null) {
      _selectedGender = kos.genderType;
      _selectedFacilities.addAll(kos.facilities);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OwnerKosProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _roomsController.dispose();
    _whatsappController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final price = Validators.parseIntValue(_priceController.text)!;
    final rooms = Validators.parseIntValue(_roomsController.text)!;
    final facilities = Validators.standardFacilities
        .where(_selectedFacilities.contains)
        .toList();

    final draft = KosDraft(
      name: _nameController.text,
      area: _areaController.text,
      address: _addressController.text,
      pricePerMonth: price,
      genderType: _selectedGender!,
      availableRooms: rooms,
      facilities: facilities,
      contactWhatsapp: _whatsappController.text,
      description: _descriptionController.text,
    );

    final ownerKosProvider = context.read<OwnerKosProvider>();
    final KosModel? savedKos;

    if (widget.isEditMode) {
      savedKos = await ownerKosProvider.updateKos(
        kosId: widget.existingKos!.id,
        draft: draft,
      );
    } else {
      final ownerId = context.read<AuthProvider>().currentUserId;
      if (ownerId == null || ownerId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sesi pemilik tidak ditemukan. Silakan masuk ulang.'),
          ),
        );
        return;
      }
      savedKos = await ownerKosProvider.createKos(
        ownerId: ownerId,
        draft: draft,
      );
    }

    if (savedKos != null && mounted) {
      try {
        Provider.of<KosListProvider>(context, listen: false).loadKos();
      } on ProviderNotFoundException {
        // Aman diabaikan bila form dibuka terisolasi pada widget test.
      }
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Ubah Kos' : 'Tambah Kos'),
      ),
      body: Consumer<OwnerKosProvider>(
        builder: (context, ownerKosProvider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ownerKosProvider.errorMessage != null) ...[
                    Material(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ownerKosProvider.errorMessage!,
                                style: TextStyle(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    key: const Key('kos_name_field'),
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kos *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        Validators.validateRequiredText(v, 'Nama kos'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_area_field'),
                    controller: _areaController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Area *',
                      hintText: 'Contoh: Kampus Tengah / Banyuasri',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        Validators.validateRequiredText(v, 'Area'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_address_field'),
                    controller: _addressController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Lengkap *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        Validators.validateRequiredText(v, 'Alamat lengkap'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_price_field'),
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Harga per Bulan (Rp) *',
                      hintText: 'Contoh: 650000',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.validatePricePerMonth,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: const Key('kos_gender_field'),
                    initialValue: _selectedGender,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Kos *',
                      border: OutlineInputBorder(),
                    ),
                    items: Validators.genderTypes
                        .map(
                          (gender) => DropdownMenuItem<String>(
                            value: gender,
                            child: Text(gender),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedGender = value),
                    validator: Validators.validateGenderType,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_rooms_field'),
                    controller: _roomsController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Kamar Kosong *',
                      hintText: 'Isi 0 jika penuh',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.validateAvailableRooms,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Fasilitas Baku',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: Validators.standardFacilities
                        .map(
                          (facility) => FilterChip(
                            label: Text(facility),
                            selected: _selectedFacilities.contains(facility),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedFacilities.add(facility);
                                } else {
                                  _selectedFacilities.remove(facility);
                                }
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_whatsapp_field'),
                    controller: _whatsappController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp Kontak *',
                      hintText: 'Contoh: 081234567890',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.validateWhatsapp,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('kos_description_field'),
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi (Opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('kos_submit_button'),
                    onPressed: ownerKosProvider.isSubmitting ? null : _submit,
                    child: ownerKosProvider.isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.isEditMode ? 'Simpan Perubahan' : 'Simpan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
