# StokKu v2

Aplikasi inventaris barang berbasis Flutter. **Tugas 1** (CRUD + penyimpanan lokal) dikembangkan
pada **Tugas 2** (TI253304 Aplikasi Berbasis Platform) dengan **API eksternal** dan **fitur device**:
lokasi penyimpanan barang diisi otomatis dari **GPS** dan **Nominatim (OpenStreetMap)**.

## Kondisi awal (Tugas 1) dan perubahan (Tugas 2)

| Aspek | Tugas 1 | Tugas 2 (perubahan) |
| --- | --- | --- |
| Fitur | Login, menu (Data \| Profil), CRUD barang, pencarian, ringkasan | Semua fitur lama dipertahankan |
| Penyimpanan | SharedPreferences (JSON) | Sama; `Item` ditambah field opsional `lokasi` (data lama tetap terbaca) |
| API eksternal | - | Nominatim: `/reverse` (koordinat → alamat) dan `/search` (alamat → daftar kandidat) |
| Fitur device | - | GPS (`geolocator`), sekali ambil saat tombol ditekan |
| Arsitektur | View → ViewModel → Repository | + lapisan **Service** (`lib/services`) untuk API dan GPS |
| Test | 1 widget test | + test model, service (HTTP palsu), ViewModel (GPS/API palsu), widget |

Tag Git `tugas1-final` menandai keadaan Tugas 1; pekerjaan Tugas 2 ada di branch `tugas2`.

## Fitur baru

1. **Pakai lokasi saya** (form barang): izin → GPS → Nominatim `/reverse` → alamat terisi otomatis dan disimpan
   bersama barang (koordinat dibulatkan 5 desimal).
2. **Cari alamat** (alternatif bila izin ditolak): ketik alamat → daftar kandidat Nominatim `/search` → pilih.
3. **Urutkan dari yang terdekat** (daftar barang): jarak dari posisi GPS saat ini ke lokasi tiap barang (Haversine).
4. **Buka di peta**: membuka titik di aplikasi peta/browser.
5. Penanganan kegagalan: layanan lokasi mati, izin ditolak, izin ditolak permanen (tombol *Buka pengaturan*),
   GPS timeout, offline, timeout API, 429, 4xx, 5xx, data rusak, alamat tidak ditemukan. Aplikasi tidak crash;
   bila GPS berhasil tetapi API gagal, koordinat tetap tersimpan dan alamat bisa diisi manual.

## Arsitektur

```
View (lib/views)  →  ViewModel (lib/viewmodels)  →  Repository / Service
                                                      ├─ ItemRepository        → SharedPreferences
                                                      ├─ GeocodingService      → Nominatim (http)
                                                      └─ LocationService       → GPS (geolocator)
```

- `lib/models`: `Item`, `StorageLocation`, `GeoPlace`
- `lib/services`: kontrak (`GeocodingService`, `LocationService`) + implementasi
  (`NominatimGeocodingService`, `GeolocatorLocationService`) + `ApiException` / `DeviceException`
- `lib/viewmodels`: `ItemViewModel`, `LocationPickerViewModel`, `AuthViewModel`
- `lib/utils`: `geo.dart` (jarak, pembulatan koordinat, tautan peta), `format.dart`
- `test`: fake service (`test/fakes.dart`) sehingga test tidak memakai jaringan/GPS asli

## API: Nominatim (OpenStreetMap)

- Endpoint: `https://nominatim.openstreetmap.org/reverse` dan `/search` (format `jsonv2`, `accept-language=id`).
- **Tanpa API key.** Wajib User-Agent yang mengidentifikasi aplikasi; kontak opsional lewat
  `--dart-define=NOMINATIM_CONTACT=emailanda@contoh.com` (tidak ditulis di kode/Git).
- Maksimal 1 request per detik (dijaga di `NominatimGeocodingService`); pencarian dijalankan saat tombol ditekan,
  bukan setiap ketikan.
- Atribusi: © OpenStreetMap contributors (ditampilkan di form, halaman cari alamat, dan Profil).
- Web tidak ditargetkan; fokus Android dan iOS.

## Izin per platform

| | Android | iOS |
| --- | --- | --- |
| Deklarasi | `AndroidManifest.xml`: `INTERNET`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | `Info.plist`: `NSLocationWhenInUseUsageDescription` |
| Diminta | Saat tombol "Pakai lokasi saya" / "Urutkan terdekat" ditekan | Sama |
| Jenis | Saat dipakai (tanpa izin latar belakang) | Saat dipakai |

Potongan siap tempel: folder `platform-config/`.

## Menjalankan

```bash
git checkout -b tugas2            # setelah memberi tag tugas1-final
# salin isi paket ini (lib/, test/, pubspec.yaml, README.md) ke project, lalu:
flutter pub get
flutter analyze
flutter test
flutter run                       # pilih iOS Simulator atau HP Android
# opsional, kontak untuk User-Agent Nominatim:
flutter run --dart-define=NOMINATIM_CONTACT=emailanda@contoh.com
```

- **iOS Simulator**: atur lokasi lewat *Features → Location → Custom Location*.
- **HP Android**: aktifkan USB debugging; GPS asli. Uji izin ditolak lewat Pengaturan → Aplikasi → Izin.
- Setelah menambah package, lakukan *stop* lalu jalankan ulang penuh (bukan hot reload) agar plugin terdaftar.
- Akun demo: lihat `lib/repositories/auth_repository.dart`.

## Privasi

- Data pribadi: koordinat GPS saat tombol ditekan (bisa menunjukkan lokasi rumah bila barang disimpan di rumah).
- Koordinat dikirim ke Nominatim (pihak ketiga) hanya untuk diubah menjadi alamat; tidak ada server milik sendiri.
- Disimpan lokal di HP bersama barang; dihapus lewat *Hapus lokasi* atau menghapus barang.
- Posisi untuk mode "terdekat" hanya di memori dan dibuang saat mode dimatikan. Tidak ada pelacakan latar belakang.

## Batasan

- Alamat bergantung pada kelengkapan data OpenStreetMap; di area tanpa data, alamat bisa kosong dan diisi manual.
- Posisi mode "terdekat" tidak diperbarui otomatis; matikan lalu nyalakan lagi untuk memperbarui.

## Catatan penggunaan AI

Perancangan dan penulisan sebagian kode serta dokumentasi dibantu Claude (Anthropic). Seluruh kode ditinjau,
dijalankan, dan diuji oleh penulis.
