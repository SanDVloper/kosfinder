import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:url_launcher/url_launcher.dart';

/// Fungsi pembuka URL eksternal (dapat di-override saat pengujian).
typedef LaunchExternalUrl = Future<bool> Function(Uri uri);

/// Fungsi penyalin teks ke clipboard (dapat di-override saat pengujian).
typedef CopyToClipboard = Future<void> Function(String text);

/// Layar detail lengkap informasi kos serta tombol hubungi pemilik via WhatsApp/salin nomor.
class KosDetailScreen extends StatelessWidget {
  /// Data kos yang ditampilkan.
  final KosModel kos;

  /// Optional override peluncur URL eksternal untuk unit/widget test.
  final LaunchExternalUrl? launchExternalUrl;

  /// Optional override salin clipboard untuk unit/widget test.
  final CopyToClipboard? copyToClipboard;

  /// Membuat [KosDetailScreen].
  const KosDetailScreen({
    super.key,
    required this.kos,
    this.launchExternalUrl,
    this.copyToClipboard,
  });

  /// Mengonversi nomor telepon [rawPhone] menjadi URI `https://wa.me/...`, atau `null` bila kosong.
  static Uri? buildWhatsAppUri(String rawPhone, {String? kosName}) {
    final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;

    final normalized = digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : digits;

    final trimmedName = kosName?.trim();
    if (trimmedName != null && trimmedName.isNotEmpty) {
      return Uri.https('wa.me', '/$normalized', <String, String>{
        'text':
            'Halo, saya tertarik dengan $trimmedName di KosFinder. Apakah masih ada kamar tersedia?',
      });
    }
    return Uri.https('wa.me', '/$normalized');
  }

  static Future<bool> _defaultLaunchUrl(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> _defaultCopyToClipboard(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    final uri = buildWhatsAppUri(kos.contactWhatsapp, kosName: kos.name);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor WhatsApp tidak valid. Silakan salin nomor kontak.'),
        ),
      );
      return;
    }

    var launched = false;
    try {
      final launcher = launchExternalUrl ?? _defaultLaunchUrl;
      launched = await launcher(uri);
    } catch (_) {
      launched = false;
    }

    if (!context.mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Tidak dapat membuka WhatsApp. Silakan salin nomor kontak secara manual.',
          ),
          action: SnackBarAction(
            label: 'Salin',
            onPressed: () => _copyContact(context),
          ),
        ),
      );
    }
  }

  Future<void> _copyContact(BuildContext context) async {
    final copyFn = copyToClipboard ?? _defaultCopyToClipboard;
    await copyFn(kos.contactWhatsapp);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor kontak berhasil disalin.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kos'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kos.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DetailBadge(
                          label: kos.genderType,
                          backgroundColor: colorScheme.secondaryContainer,
                          textColor: colorScheme.onSecondaryContainer,
                        ),
                        _DetailBadge(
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
                    const SizedBox(height: 14),
                    Text(
                      '${Validators.formatRupiah(kos.pricePerMonth)} / bulan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Area',
                      value: kos.area,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.home_outlined,
                      label: 'Alamat',
                      value: kos.address,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fasilitas',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (kos.facilities.isEmpty)
                      Text(
                        'Belum ada informasi fasilitas.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: kos.facilities
                            .map(
                              (facility) => _DetailBadge(
                                label: facility,
                                backgroundColor:
                                    colorScheme.surfaceContainerHighest,
                                textColor: colorScheme.onSurfaceVariant,
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
            ),
            if (kos.description != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deskripsi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        kos.description!,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kontak Pemilik',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.phone_outlined,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            kos.contactWhatsapp,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openWhatsApp(context),
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Hubungi via WhatsApp'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _copyContact(context),
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Salin Nomor'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(value, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _DetailBadge({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
