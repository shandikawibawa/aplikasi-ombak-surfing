# Info Ombak untuk Surfing

Aplikasi mobile Flutter yang mengambil data tinggi ombak dan kecepatan angin dari internet, lalu memberi penilaian kondisi surfing (Bagus, Sedang, Buruk) untuk pantai favorit. Pengguna dapat menambah, melihat, mengubah, dan menghapus pantai favoritnya sendiri.

Proyek UAS Pemrograman Mobile (IF23P1903), Kelas TI PAGI2 (Kelas B).

## Identitas

| | |
|---|---|
| Nama | Kadek Shandika Wibawa |
| NIM | 2401020062 |
| Judul Aplikasi | Info Ombak untuk Surfing |
| Dosen | Ida Bagus Kresna Sudiatmika, S.Kom., M.T. |

## Fitur

**Fitur utama**
- Daftar pantai favorit (nama, lintang, bujur) dengan penilaian kondisi saat ini (Bagus, Sedang, Buruk) beserta tinggi ombak dan kecepatan angin pada jam yang sedang berlangsung.
- Prakiraan tinggi ombak dan kecepatan angin dari API publik Open-Meteo (Marine dan Forecast) menggunakan paket `http`.
- Halaman detail pantai berisi prakiraan per jam untuk hari ini dan besok, lengkap dengan penilaian kondisi setiap jam.
- Kartu "Jam Terbaik Hari Ini".
- Data terakhir disimpan di perangkat dan tetap bisa dilihat tanpa internet, lengkap dengan waktu pembaruannya.
- Bonus: lokasi pantai ditampilkan di peta (flutter_map dan OpenStreetMap, tanpa API key).

**CRUD pantai favorit**
- Tambah pantai lewat tombol **+** di halaman utama.
- Lihat daftar pantai di halaman utama dan detail pantai di halaman detail.
- Ubah pantai lewat ikon edit di halaman detail.
- Hapus pantai lewat ikon hapus di halaman detail (dengan dialog konfirmasi).
- Daftar pantai disimpan di perangkat dan tetap ada setelah aplikasi ditutup.

**Validasi form**
- Nama: wajib diisi, tidak boleh hanya spasi, maksimal 50 karakter.
- Lintang: wajib diisi, berupa angka antara -90 dan 90 (koma atau titik desimal).
- Bujur: wajib diisi, berupa angka antara -180 dan 180 (koma atau titik desimal).
- Setiap kesalahan menampilkan pesan error yang jelas di bawah kolom isian.

**Tampilan kondisi data**
- Memuat: indikator loading.
- Kosong: pesan "Belum ada pantai favorit. Tekan + untuk menambah." dan "Belum ada data" jika prakiraan belum tersedia.
- Error: pesan kesalahan dengan tombol "Coba Lagi", serta banner offline saat memakai data tersimpan.

## Layar

| No | Layar | Fungsi |
|---|---|---|
| 1 | `HomeScreen` | Daftar pantai favorit dan penilaian kondisi saat ini |
| 2 | `BeachDetailScreen` | Peta, jam terbaik, prakiraan per jam, tombol ubah dan hapus |
| 3 | `BeachFormScreen` | Form tambah dan ubah pantai dengan validasi |
| 4 | `SurfGuideScreen` | Panduan kriteria kondisi dan sumber data |

Semua layar terhubung dengan `Navigator`.

## Aturan Bisnis

Penilaian dihitung oleh fungsi Dart biasa (tanpa widget) di `lib/logic/surf_evaluator.dart`.

| Kondisi | Aturan |
|---|---|
| Bagus | Tinggi ombak 1,0 sampai 2,5 meter dan angin di bawah 15 km/jam |
| Sedang | Bukan Bagus, tetapi tinggi ombak 0,5 sampai 3,0 meter dan angin di bawah 25 km/jam |
| Buruk | Selain dua kondisi di atas |

Batas tinggi ombak bersifat inklusif, batas angin bersifat "di bawah".

Jam terbaik hari ini adalah jam dengan kondisi terbaik (Bagus lebih baik dari Sedang, lalu Buruk). Jika ada beberapa jam dengan kondisi sama, dipilih yang paling pagi.

Contoh uji:

| Tinggi ombak | Angin | Hasil |
|---|---|---|
| 1,5 m | 10 km/jam | Bagus |
| 0,8 m | 20 km/jam | Sedang |
| 3,5 m | 5 km/jam | Buruk |

## Arsitektur

State management memakai **Provider** (`BeachProvider` dengan `ChangeNotifier`). Setiap perubahan daftar pantai disimpan ke perangkat lalu memanggil `notifyListeners()` sehingga tampilan ikut diperbarui.

Data disimpan di perangkat dengan `shared_preferences`. Model `Beach` dan `HourlyForecast` memiliki `toMap`/`fromMap` (atau `toJson`/`fromJson`) untuk menyimpan dan membaca data.

Pengambilan data prakiraan dibatasi maksimal 2 pantai bersamaan dan mencoba ulang satu kali saat server Open-Meteo membalas HTTP 429, agar tidak terkena pembatasan permintaan.

## Struktur Proyek

```
lib/
  logic/       aturan bisnis (surf_evaluator, beach_validator, date_formatter)
  models/      model data (Beach, HourlyForecast)
  providers/   state management (BeachProvider)
  services/    pemanggilan API, penyimpanan lokal, repository
  screens/     HomeScreen, BeachDetailScreen, BeachFormScreen, SurfGuideScreen
  widgets/     komponen tampilan yang dipakai ulang
  main.dart
test/          unit test dan widget test
```

## Cara Menjalankan

Prasyarat: Flutter versi stable terbaru (Dart 3) dan koneksi internet untuk pengambilan data pertama kali.

```bash
git clone https://github.com/shandikawibawa/aplikasi-ombak-surfing.git
cd aplikasi-ombak-surfing
flutter pub get
flutter run
```

Pilihan perangkat (lihat daftar dengan `flutter devices`):

```bash
flutter run -d chrome          # browser
flutter run -d <id-perangkat>  # emulator atau HP Android
```

Menjalankan unit test dan analisis kode:

```bash
flutter test
flutter analyze
```

Membuat APK release:

```bash
flutter build apk --release
```

File APK berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Pengujian

Proyek memiliki 43 test (unit test dan widget test) di folder `test/`:

- `surf_evaluator_test.dart`: aturan penilaian (termasuk tiga contoh uji wajib dan kasus batas) dan pemilihan jam terbaik.
- `beach_validator_test.dart`: validasi nama, lintang, dan bujur.
- `beach_provider_test.dart`: tambah, ubah, hapus, dan persistensi pantai.
- `surf_api_service_test.dart`: penggabungan data ombak dan angin, penanganan error, dan retry saat HTTP 429.
- `home_screen_test.dart` dan `navigation_crud_test.dart`: tampilan halaman utama, navigasi, dan alur CRUD.

## Screenshot

**Screenshot 1**

<img width="640" alt="Screenshot 1" src="https://github.com/user-attachments/assets/dfbb1111-2495-4a5a-8864-9a9074225c09" />

**Screenshot 2**

<img width="640" alt="Screenshot 2" src="https://github.com/user-attachments/assets/145153a4-437d-4f5f-9a4a-4fcaf0d94dd8" />

**Screenshot 3**

<img width="640" alt="Screenshot 3" src="https://github.com/user-attachments/assets/757fb4a3-0c46-4ce7-934e-e21d40a1eb62" />

**Screenshot 4**

<img width="640" alt="Screenshot 4" src="https://github.com/user-attachments/assets/12ee122d-a60b-4ffd-a37a-9fb6d5c12663" />

**Screenshot 5**

<img width="640" alt="Screenshot 5" src="https://github.com/user-attachments/assets/1d7c12e6-72b7-4ad0-a14c-38dd3fbdb163" />

## Teknologi

- Flutter dan Dart 3
- `provider` untuk state management
- `shared_preferences` untuk penyimpanan lokal
- `http` untuk pemanggilan API
- `flutter_map` dan OpenStreetMap untuk peta
- API publik [Open-Meteo Marine](https://open-meteo.com/en/docs/marine-weather-api) dan [Open-Meteo Forecast](https://open-meteo.com/en/docs)
