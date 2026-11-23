import 'package:flutter/material.dart';

import '../../viewmodels/location_picker_viewmodel.dart';
import '../search_address_page.dart';

/// Bagian "Lokasi penyimpanan" pada form barang.
/// Tombol GPS + alamat otomatis, alternatif cari alamat, dan pesan
/// ramah untuk setiap cabang kegagalan (izin ditolak, GPS mati, API gagal).
class LocationSection extends StatefulWidget {
  const LocationSection({super.key, required this.viewModel});

  final LocationPickerViewModel viewModel;

  @override
  State<LocationSection> createState() => _LocationSectionState();
}

class _LocationSectionState extends State<LocationSection> {
  late final TextEditingController _addressC;

  @override
  void initState() {
    super.initState();
    _addressC = TextEditingController(
      text: widget.viewModel.selected?.alamat ?? '',
    );
    widget.viewModel.addListener(_syncAddress);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncAddress);
    _addressC.dispose();
    super.dispose();
  }

  /// Menyamakan kolom alamat dengan state (mis. setelah alamat dari API tiba).
  void _syncAddress() {
    final address = widget.viewModel.selected?.alamat ?? '';
    if (_addressC.text != address) _addressC.text = address;
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SearchAddressPage(viewModel: widget.viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final selected = vm.selected;
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.place_outlined,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Lokasi penyimpanan (opsional)',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Isi otomatis dari GPS, atau cari alamat secara manual.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: vm.busy ? null : vm.useMyLocation,
                      icon: vm.busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(
                        vm.busy ? 'Mencari lokasi...' : 'Pakai lokasi saya',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: vm.busy ? null : _openSearch,
                      icon: const Icon(Icons.search),
                      label: const Text('Cari alamat'),
                    ),
                  ],
                ),
                if (vm.message != null) ...[
                  const SizedBox(height: 12),
                  _IssueBanner(viewModel: vm, onSearch: _openSearch),
                ],
                if (selected != null) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressC,
                    minLines: 1,
                    maxLines: 3,
                    onChanged: vm.setManualAddress,
                    decoration: const InputDecoration(
                      labelText: 'Alamat lokasi',
                      helperText:
                          'Dapat diedit. Data peta © OpenStreetMap contributors',
                      helperMaxLines: 2,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Isi alamat, atau ambil alamat ulang'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Koordinat: ${selected.latitude.toStringAsFixed(5)}, '
                    '${selected.longitude.toStringAsFixed(5)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: vm.clear,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus lokasi'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Pesan kegagalan + tombol aksi yang sesuai penyebabnya.
class _IssueBanner extends StatelessWidget {
  const _IssueBanner({required this.viewModel, required this.onSearch});

  final LocationPickerViewModel viewModel;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final action = switch (viewModel.issue) {
      LocationIssue.serviceDisabled => TextButton(
          onPressed: viewModel.openLocationSettings,
          child: const Text('Nyalakan lokasi'),
        ),
      LocationIssue.denied => TextButton(
          onPressed: onSearch,
          child: const Text('Cari alamat'),
        ),
      LocationIssue.deniedForever => TextButton(
          onPressed: viewModel.openAppSettings,
          child: const Text('Buka pengaturan'),
        ),
      LocationIssue.timeout => TextButton(
          onPressed: viewModel.useMyLocation,
          child: const Text('Coba lagi'),
        ),
      LocationIssue.geocodingFailed => TextButton(
          onPressed: viewModel.retryAddress,
          child: const Text('Coba lagi'),
        ),
      LocationIssue.none => null,
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            viewModel.message!,
            style: TextStyle(color: scheme.onErrorContainer),
          ),
          if (action != null)
            Align(alignment: Alignment.centerRight, child: action),
        ],
      ),
    );
  }
}
