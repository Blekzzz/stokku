import 'package:flutter/material.dart';

import '../models/geo_place.dart';
import '../viewmodels/location_picker_viewmodel.dart';

/// Alternatif saat izin lokasi ditolak: cari alamat (Nominatim /search),
/// hasilnya berupa daftar kartu untuk dipilih. Pencarian dijalankan saat
/// tombol/enter ditekan (bukan setiap ketikan) agar sesuai batas 1 req/detik.
class SearchAddressPage extends StatefulWidget {
  const SearchAddressPage({super.key, required this.viewModel});

  final LocationPickerViewModel viewModel;

  @override
  State<SearchAddressPage> createState() => _SearchAddressPageState();
}

class _SearchAddressPageState extends State<SearchAddressPage> {
  final _queryC = TextEditingController();

  @override
  void dispose() {
    _queryC.dispose();
    super.dispose();
  }

  void _submit() => widget.viewModel.search(_queryC.text);

  void _choose(GeoPlace place) {
    widget.viewModel.selectPlace(place);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Cari alamat')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _queryC,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Contoh: Jalan Sudirman Denpasar',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Cari',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _submit,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: vm,
                builder: (context, _) => _buildBody(context, vm),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Data alamat © OpenStreetMap contributors (Nominatim)',
                style: TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, LocationPickerViewModel vm) {
    if (vm.searching) {
      return const Center(child: CircularProgressIndicator());
    }
    final error = vm.searchMessage;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 8),
              Text(error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: _submit,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (!vm.searched) {
      return const Center(child: Text('Ketik alamat lalu tekan cari.'));
    }
    if (vm.results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Alamat tidak ditemukan. Coba kata kunci lain.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: vm.results.length,
      itemBuilder: (context, i) {
        final place = vm.results[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(place.alamatRingkas),
            subtitle: Text(
              place.displayName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _choose(place),
          ),
        );
      },
    );
  }
}
