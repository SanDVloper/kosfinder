import 'package:flutter/material.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/owner_auth_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

/// Layar utama pencari kos tanpa login yang menampilkan daftar, pencarian, filter, dan urutan kos.
class KosListScreen extends StatefulWidget {
  /// Pesan error konfigurasi awal jika inisialisasi Supabase gagal.
  final String? configError;

  /// Membuat [KosListScreen].
  const KosListScreen({super.key, this.configError});

  /// Mengubah input teks harga menjadi bilangan bulat, atau `null` bila kosong.
  static int? parsePriceInput(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  /// Memvalidasi rentang harga minimum dan maksimum.
  static String? validatePriceRange(int? minPrice, int? maxPrice) {
    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      return 'Harga minimum tidak boleh lebih besar dari harga maksimum.';
    }
    return null;
  }

  /// Mengembalikan label teks bahasa Indonesia untuk [order].
  static String sortOrderLabel(KosSortOrder order) {
    return switch (order) {
      KosSortOrder.newest => 'Terbaru',
      KosSortOrder.cheapest => 'Termurah',
      KosSortOrder.mostExpensive => 'Termahal',
    };
  }

  /// Menghitung jumlah kriteria filter aktif (di luar pencarian area dan urutan).
  static int countActiveFilterCriteria(KosQueryFilter filter) {
    final hasPrice = filter.minPrice != null || filter.maxPrice != null ? 1 : 0;
    final hasGender = filter.normalizedGender != null ? 1 : 0;
    return hasPrice + hasGender + filter.facilities.length;
  }

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final TextEditingController _areaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.configError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<KosListProvider>();
        if (!provider.hasLoaded && !provider.isLoading) {
          provider.loadKos();
        }
      });
    }
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _resetAllFilters(KosListProvider provider) {
    _areaController.clear();
    setState(() {});
    return provider.resetFilters();
  }

  Future<void> _openOwnerArea(BuildContext context) async {
    final isLoggedIn = context.read<AuthProvider>().isLoggedIn;
    final kosListProvider =
        widget.configError == null ? context.read<KosListProvider>() : null;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => isLoggedIn
            ? const OwnerDashboardScreen()
            : const OwnerAuthScreen(),
      ),
    );
    if (mounted && kosListProvider != null) {
      await kosListProvider.loadKos();
    }
  }

  Future<void> _showFilterSheet(
    BuildContext context,
    KosListProvider provider,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FilterBottomSheet(
        initialFilter: provider.filter,
        onApply: ({
          required int? minPrice,
          required int? maxPrice,
          required String? genderType,
          required List<String> facilities,
        }) {
          provider.applyFilters(
            areaQuery: _areaController.text,
            minPrice: minPrice,
            clearMinPrice: minPrice == null,
            maxPrice: maxPrice,
            clearMaxPrice: maxPrice == null,
            genderType: genderType,
            clearGenderType: genderType == null,
            facilities: facilities,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          TextButton.icon(
            key: const Key('owner_access_button'),
            onPressed: () => _openOwnerArea(context),
            icon: const Icon(Icons.person_outline, size: 20),
            label: const Text('Pemilik'),
          ),
          IconButton(
            tooltip: 'Tentang Aplikasi',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: widget.configError != null
          ? _StatusStateView(
              icon: Icons.error_outline,
              title: 'Konfigurasi Tidak Valid',
              message: widget.configError!,
            )
          : Consumer<KosListProvider>(
              builder: (context, provider, _) {
                final filterCount = KosListScreen.countActiveFilterCriteria(
                  provider.filter,
                );

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        children: [
                          TextField(
                            key: const Key('area_search_field'),
                            controller: _areaController,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Cari area kos (mis. Banyuasri)',
                              prefixIcon: const Icon(Icons.search),
                              border: const OutlineInputBorder(),
                              isDense: true,
                              suffixIcon: _areaController.text.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Hapus pencarian',
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _areaController.clear();
                                        setState(() {});
                                        provider.setAreaQuery('');
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                            onSubmitted: provider.setAreaQuery,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                key: const Key('open_filter_button'),
                                onPressed: () =>
                                    _showFilterSheet(context, provider),
                                icon: const Icon(Icons.tune, size: 18),
                                label: Text(
                                  filterCount > 0
                                      ? 'Filter ($filterCount)'
                                      : 'Filter',
                                ),
                              ),
                              const SizedBox(width: 8),
                              DropdownButton<KosSortOrder>(
                                key: const Key('sort_dropdown'),
                                value: provider.sortOrder,
                                underline: const SizedBox.shrink(),
                                items: KosSortOrder.values
                                    .map(
                                      (order) => DropdownMenuItem<KosSortOrder>(
                                        value: order,
                                        child: Text(
                                          KosListScreen.sortOrderLabel(order),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (order) {
                                  if (order != null) {
                                    provider.setSortOrder(order);
                                  }
                                },
                              ),
                              if (provider.hasActiveFilters) ...[
                                const Spacer(),
                                TextButton(
                                  onPressed: () => _resetAllFilters(provider),
                                  child: const Text('Reset'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: _buildListContent(context, provider)),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildListContent(BuildContext context, KosListProvider provider) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat daftar kos...'),
          ],
        ),
      );
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return _StatusStateView(
        icon: Icons.wifi_off_rounded,
        title: 'Gagal Memuat Data',
        message: provider.errorMessage!,
        action: FilledButton.icon(
          onPressed: provider.loadKos,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    if (provider.isFilterResultEmpty) {
      return _StatusStateView(
        icon: Icons.search_off_rounded,
        title: 'Tidak ada kos yang sesuai',
        message:
            'Coba ubah kata kunci area atau kriteria filter yang dipilih.',
        action: FilledButton.icon(
          onPressed: () => _resetAllFilters(provider),
          icon: const Icon(Icons.restart_alt),
          label: const Text('Reset Filter'),
        ),
      );
    }

    if (provider.isEmpty) {
      return _StatusStateView(
        icon: Icons.home_work_outlined,
        title: 'Belum ada data kos',
        message: 'Daftar kos di sekitar kampus belum tersedia saat ini.',
        action: OutlinedButton.icon(
          onPressed: provider.loadKos,
          icon: const Icon(Icons.refresh),
          label: const Text('Muat Ulang'),
        ),
      );
    }

    return Column(
      children: [
        if (provider.errorMessage != null)
          _RetryBanner(
            message: provider.errorMessage!,
            onRetry: provider.loadKos,
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: provider.loadKos,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: provider.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _KosCard(kos: provider.items[index]);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterBottomSheet extends StatefulWidget {
  final KosQueryFilter initialFilter;
  final void Function({
    required int? minPrice,
    required int? maxPrice,
    required String? genderType,
    required List<String> facilities,
  }) onApply;

  const _FilterBottomSheet({
    required this.initialFilter,
    required this.onApply,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  String? _selectedGender;
  late final Set<String> _selectedFacilities;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _minPriceController = TextEditingController(
      text: widget.initialFilter.minPrice?.toString() ?? '',
    );
    _maxPriceController = TextEditingController(
      text: widget.initialFilter.maxPrice?.toString() ?? '',
    );
    _selectedGender = widget.initialFilter.normalizedGender;
    _selectedFacilities = Set<String>.from(widget.initialFilter.facilities);
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _resetSheetSelections() {
    _minPriceController.clear();
    _maxPriceController.clear();
    setState(() {
      _selectedGender = null;
      _selectedFacilities.clear();
      _validationError = null;
    });
  }

  void _submit() {
    final minPrice = KosListScreen.parsePriceInput(_minPriceController.text);
    final maxPrice = KosListScreen.parsePriceInput(_maxPriceController.text);
    final error = KosListScreen.validatePriceRange(minPrice, maxPrice);

    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    Navigator.of(context).pop();
    widget.onApply(
      minPrice: minPrice,
      maxPrice: maxPrice,
      genderType: _selectedGender,
      facilities: Validators.standardFacilities
          .where(_selectedFacilities.contains)
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter Kos',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: _resetSheetSelections,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Harga per bulan (Rp)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('min_price_field'),
                    controller: _minPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga Min / bulan',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const Key('max_price_field'),
                    controller: _maxPriceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga Max / bulan',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 8),
              Text(
                _validationError!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Jenis Kos',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _selectedGender == null,
                  onSelected: (_) => setState(() => _selectedGender = null),
                ),
                ...Validators.genderTypes.map(
                  (gender) => ChoiceChip(
                    label: Text(gender),
                    selected: _selectedGender == gender,
                    onSelected: (_) =>
                        setState(() => _selectedGender = gender),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Fasilitas (harus memiliki semua)',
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
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('apply_filter_button'),
              onPressed: _submit,
              child: const Text('Terapkan Filter'),
            ),
          ],
        ),
      ),
    );
  }
}

class _KosCard extends StatelessWidget {
  final KosModel kos;

  const _KosCard({required this.kos});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KosDetailScreen(kos: kos),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      kos.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Badge(
                    label: kos.genderType,
                    backgroundColor: colorScheme.secondaryContainer,
                    textColor: colorScheme.onSecondaryContainer,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      kos.area,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${Validators.formatRupiah(kos.pricePerMonth)} / bulan',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Badge(
                    key: Key('kos_room_badge_${kos.id}'),
                    label: kos.isFull
                        ? 'Penuh'
                        : '${kos.availableRooms} kamar tersedia',
                    backgroundColor: kos.isFull
                        ? colorScheme.errorContainer
                        : colorScheme.primaryContainer,
                    textColor: kos.isFull
                        ? colorScheme.onErrorContainer
                        : colorScheme.onPrimaryContainer,
                  ),
                ],
              ),
              if (kos.facilities.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kos.facilities
                      .map(
                        (facility) => _Badge(
                          label: facility,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          textColor: colorScheme.onSurfaceVariant,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _Badge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _RetryBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RetryBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: colorScheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _StatusStateView({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
