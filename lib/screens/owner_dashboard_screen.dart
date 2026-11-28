import 'package:flutter/material.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:provider/provider.dart';

/// Halaman pengelolaan kos milik pemilik yang telah login.
class OwnerDashboardScreen extends StatefulWidget {
  /// Callback opsional saat tombol Tambah Kos ditekan.
  final VoidCallback? onAddKos;

  /// Callback opsional saat tombol Ubah pada kartu kos ditekan.
  final ValueChanged<KosModel>? onEditKos;

  /// Membuat [OwnerDashboardScreen].
  const OwnerDashboardScreen({
    super.key,
    this.onAddKos,
    this.onEditKos,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      if (authProvider.isLoggedIn && authProvider.profile == null) {
        authProvider.refreshSession();
      }

      final ownerKosProvider = _maybeOwnerKosProvider(context, listen: false);
      final ownerId = authProvider.currentUserId;
      if (ownerKosProvider != null &&
          ownerId != null &&
          ownerId.isNotEmpty &&
          !ownerKosProvider.hasLoaded &&
          !ownerKosProvider.isLoading) {
        ownerKosProvider.loadOwnerKos(ownerId);
      }
    });
  }

  OwnerKosProvider? _maybeOwnerKosProvider(
    BuildContext context, {
    required bool listen,
  }) {
    try {
      return Provider.of<OwnerKosProvider>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _handleAddKos(BuildContext context) async {
    if (widget.onAddKos != null) {
      widget.onAddKos!();
      return;
    }

    final initialWhatsapp = context.read<AuthProvider>().profile?.whatsapp;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(initialWhatsapp: initialWhatsapp),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kos berhasil ditambahkan.')),
      );
    }
  }

  Future<void> _handleEditKos(BuildContext context, KosModel kos) async {
    if (widget.onEditKos != null) {
      widget.onEditKos!(kos);
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(existingKos: kos),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data kos berhasil diperbarui.')),
      );
    }
  }

  Future<void> _handleDeleteKos(BuildContext context, KosModel kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Kos Permanen?'),
          content: Text(
            'Data kos "${kos.name}" akan dihapus permanen dan tidak dapat dikembalikan.',
          ),
          actions: [
            TextButton(
              key: const Key('cancel_delete_button'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const Key('confirm_delete_button'),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final ownerKosProvider = context.read<OwnerKosProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final success = await ownerKosProvider.deleteKos(kos.id);

    if (!context.mounted) {
      return;
    }

    if (success) {
      try {
        await Provider.of<KosListProvider>(context, listen: false).loadKos();
      } on ProviderNotFoundException {
        // Test atau route terisolasi mungkin tidak memasang KosListProvider.
      }
      if (!context.mounted) {
        return;
      }
      messenger.showSnackBar(
        SnackBar(content: Text('Kos "${kos.name}" berhasil dihapus.')),
      );
      return;
    }

    final errorMessage =
        ownerKosProvider.errorMessage ?? 'Gagal menghapus kos.';
    messenger.showSnackBar(
      SnackBar(content: Text(errorMessage)),
    );
  }

  Future<void> _handleAdjustRooms(
    BuildContext context,
    KosModel kos,
    int delta,
  ) async {
    final nextRooms = kos.availableRooms + delta;
    if (nextRooms < 0) {
      return;
    }

    final ownerKosProvider = context.read<OwnerKosProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final updated = await ownerKosProvider.updateAvailableRooms(
      kosId: kos.id,
      availableRooms: nextRooms,
    );

    if (!context.mounted) {
      return;
    }

    if (updated != null) {
      try {
        await Provider.of<KosListProvider>(context, listen: false).loadKos();
      } on ProviderNotFoundException {
        // Test atau route terisolasi mungkin tidak memasang KosListProvider.
      }
      if (!context.mounted) {
        return;
      }
      final statusText = updated.isFull
          ? 'Penuh (0 kamar)'
          : '${updated.availableRooms} kamar tersedia';
      messenger.showSnackBar(
        SnackBar(
          content: Text('Kamar "${kos.name}" diperbarui: $statusText.'),
        ),
      );
      return;
    }

    final errorMessage = ownerKosProvider.errorMessage ??
        'Gagal memperbarui ketersediaan kamar.';
    messenger.showSnackBar(
      SnackBar(content: Text(errorMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authProvider = context.watch<AuthProvider>();
    final ownerKosProvider = _maybeOwnerKosProvider(context, listen: true);

    final profile = authProvider.profile;
    final greetingName = profile != null && profile.fullName.trim().isNotEmpty
        ? profile.fullName
        : 'Pemilik Kos';
    final ownerId = authProvider.currentUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kos'),
        actions: [
          if (ownerKosProvider != null &&
              ownerId != null &&
              ownerId.isNotEmpty)
            IconButton(
              tooltip: 'Muat Ulang',
              icon: const Icon(Icons.refresh),
              onPressed: ownerKosProvider.isLoading
                  ? null
                  : () => ownerKosProvider.loadOwnerKos(ownerId),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_kos_fab'),
        onPressed: () => _handleAddKos(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      child: const Icon(Icons.person_outline),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, $greetingName',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (profile != null &&
                              profile.whatsapp.trim().isNotEmpty)
                            Text(
                              'WhatsApp: ${profile.whatsapp}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (ownerKosProvider != null && ownerKosProvider.hasLoaded)
                      _DashboardBadge(
                        label: '${ownerKosProvider.items.length} kos',
                        backgroundColor: colorScheme.secondaryContainer,
                        textColor: colorScheme.onSecondaryContainer,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _buildOwnerBody(
                context,
                ownerKosProvider: ownerKosProvider,
                ownerId: ownerId,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOwnerBody(
    BuildContext context, {
    required OwnerKosProvider? ownerKosProvider,
    required String? ownerId,
  }) {
    if (ownerKosProvider == null) {
      return _OwnerStateView(
        icon: Icons.apartment_rounded,
        title: 'Dashboard Pemilik Kos',
        message:
            'Daftar dan pengelolaan kos milik Anda akan tersedia pada tahap berikutnya.',
      );
    }

    if (ownerKosProvider.isLoading && ownerKosProvider.items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat daftar kos Anda...'),
          ],
        ),
      );
    }

    if (ownerKosProvider.errorMessage != null &&
        ownerKosProvider.items.isEmpty) {
      return _OwnerStateView(
        icon: Icons.wifi_off_rounded,
        title: 'Gagal Memuat Data',
        message: ownerKosProvider.errorMessage!,
        action: ownerId != null && ownerId.isNotEmpty
            ? FilledButton.icon(
                onPressed: () => ownerKosProvider.loadOwnerKos(ownerId),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              )
            : null,
      );
    }

    if (ownerKosProvider.isEmpty) {
      return _OwnerStateView(
        icon: Icons.home_work_outlined,
        title: 'Belum ada kos yang Anda kelola',
        message: 'Tambahkan kos pertama Anda agar dapat ditemukan pencari.',
        action: FilledButton.icon(
          onPressed: () => _handleAddKos(context),
          icon: const Icon(Icons.add),
          label: const Text('Tambah Kos'),
        ),
      );
    }

    return Column(
      children: [
        if (ownerKosProvider.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ownerKosProvider.errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: ownerId != null && ownerId.isNotEmpty
                ? () => ownerKosProvider.loadOwnerKos(ownerId)
                : () async {},
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: ownerKosProvider.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final kos = ownerKosProvider.items[index];
                return _OwnerKosCard(
                  kos: kos,
                  isBusy: ownerKosProvider.isSubmitting,
                  onEdit: () => _handleEditKos(context, kos),
                  onDelete: () => _handleDeleteKos(context, kos),
                  onDecreaseRooms: () => _handleAdjustRooms(context, kos, -1),
                  onIncreaseRooms: () => _handleAdjustRooms(context, kos, 1),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _OwnerKosCard extends StatelessWidget {
  final KosModel kos;
  final bool isBusy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDecreaseRooms;
  final VoidCallback onIncreaseRooms;

  const _OwnerKosCard({
    required this.kos,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onDecreaseRooms,
    required this.onIncreaseRooms,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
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
                _DashboardBadge(
                  label: kos.genderType,
                  backgroundColor: colorScheme.secondaryContainer,
                  textColor: colorScheme.onSecondaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${kos.area} • ${kos.address}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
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
                _DashboardBadge(
                  key: Key('owner_room_badge_${kos.id}'),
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
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kamar kosong',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('decrease_rooms_${kos.id}'),
                  tooltip: 'Kurangi kamar',
                  onPressed: (isBusy || kos.availableRooms <= 0)
                      ? null
                      : onDecreaseRooms,
                  icon: const Icon(Icons.remove_circle_outline),
                  visualDensity: VisualDensity.compact,
                ),
                SizedBox(
                  width: 32,
                  child: Text(
                    '${kos.availableRooms}',
                    key: Key('room_count_${kos.id}'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('increase_rooms_${kos.id}'),
                  tooltip: 'Tambah kamar',
                  onPressed: isBusy ? null : onIncreaseRooms,
                  icon: const Icon(Icons.add_circle_outline),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  key: Key('delete_kos_${kos.id}'),
                  onPressed: isBusy ? null : onDelete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Hapus'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: Key('edit_kos_${kos.id}'),
                  onPressed: isBusy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ubah'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _DashboardBadge({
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

class _OwnerStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _OwnerStateView({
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
