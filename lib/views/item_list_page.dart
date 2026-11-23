import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/item.dart';
import '../models/storage_location.dart';
import '../services/location_service.dart';
import '../utils/format.dart';
import '../utils/geo.dart';
import '../viewmodels/item_viewmodel.dart';
import '../viewmodels/location_picker_viewmodel.dart';
import 'item_form_page.dart';

class ItemListPage extends StatelessWidget {
  const ItemListPage({
    super.key,
    required this.viewModel,
    required this.pickerFactory,
  });

  final ItemViewModel viewModel;
  final LocationPickerFactory pickerFactory;

  Future<void> _openForm(BuildContext context, {Item? item}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemFormPage(
          viewModel: viewModel,
          pickerFactory: pickerFactory,
          item: item,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Item item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('"${item.nama}" akan dihapus permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await viewModel.delete(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Barang berhasil dihapus')),
    );
  }

  /// Membuka titik lokasi di aplikasi peta/browser.
  Future<void> _openMap(BuildContext context, StorageLocation lokasi) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(
        mapUri(lokasi.latitude, lokasi.longitude),
        mode: LaunchMode.externalApplication,
      );
    } on Exception {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tidak bisa membuka aplikasi peta di perangkat ini.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Inventaris')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final items = viewModel.items;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  onChanged: viewModel.setQuery,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama atau kategori',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: 'Jenis barang',
                        value: '${viewModel.totalJenis}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Total stok',
                        value: '${viewModel.totalStok}',
                      ),
                    ),
                  ],
                ),
              ),
              _NearestBar(viewModel: viewModel),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text('Belum ada data. Tekan "Tambah".'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final item = items[i];
                          return _ItemCard(
                            item: item,
                            distanceMeters: viewModel.distanceTo(item),
                            onEdit: () => _openForm(context, item: item),
                            onDelete: () => _confirmDelete(context, item),
                            onOpenMap: item.lokasi == null
                                ? null
                                : () => _openMap(context, item.lokasi!),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Chip "Urutkan terdekat" (GPS) + pesan bila izin ditolak / GPS mati.
class _NearestBar extends StatelessWidget {
  const _NearestBar({required this.viewModel});

  final ItemViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final message = viewModel.nearbyMessage;
    final action = switch (viewModel.nearbyAccess) {
      LocationAccess.deniedForever => TextButton(
          onPressed: viewModel.openAppSettings,
          child: const Text('Buka pengaturan'),
        ),
      LocationAccess.serviceDisabled => TextButton(
          onPressed: viewModel.openLocationSettings,
          child: const Text('Nyalakan lokasi'),
        ),
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilterChip(
            showCheckmark: false,
            avatar: viewModel.locating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.near_me_outlined, size: 18),
            label: Text(
              viewModel.nearestMode
                  ? 'Terdekat dari lokasi saya (aktif)'
                  : 'Urutkan dari yang terdekat',
            ),
            selected: viewModel.nearestMode,
            onSelected:
                viewModel.locating ? null : (_) => viewModel.toggleNearest(),
          ),
          if (message != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                  if (action != null)
                    Align(alignment: Alignment.centerRight, child: action),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.distanceMeters,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenMap,
  });

  final Item item;
  final double? distanceMeters;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onOpenMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lokasi = item.lokasi;
    final distance = distanceMeters;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(item.nama, style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Ubah',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onDelete,
                ),
              ],
            ),
            Text('${item.kategori} • ${item.jumlah} unit'),
            Text('Masuk: ${formatTanggal(item.tanggalMasuk)}'),
            const SizedBox(height: 4),
            _StatusChip(status: item.status),
            if (lokasi != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      lokasi.hasAddress
                          ? lokasi.alamat
                          : '${lokasi.latitude.toStringAsFixed(5)}, '
                              '${lokasi.longitude.toStringAsFixed(5)}',
                    ),
                  ),
                ],
              ),
              if (distance != null)
                Padding(
                  padding: const EdgeInsets.only(left: 22, top: 2),
                  child: Text(
                    '${formatJarak(distance)} dari lokasi Anda',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: onOpenMap,
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Buka di peta'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  Color get _color {
    switch (status) {
      case 'Tersedia':
        return Colors.green;
      case 'Dipinjam':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(color: _color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
