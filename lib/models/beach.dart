/// Model data pantai favorit.
class Beach {
  const Beach({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
}

/// Daftar pantai favorit yang ditampilkan pada halaman utama.
const List<Beach> favoriteBeaches = [
  Beach(
    id: 'uluwatu',
    name: 'Pantai Uluwatu, Bali',
    latitude: -8.8149,
    longitude: 115.0884,
  ),
  Beach(
    id: 'kuta',
    name: 'Pantai Kuta, Bali',
    latitude: -8.7185,
    longitude: 115.1686,
  ),
  Beach(
    id: 'canggu',
    name: 'Pantai Canggu, Bali',
    latitude: -8.6594,
    longitude: 115.1301,
  ),
  Beach(
    id: 'cimaja',
    name: 'Pantai Cimaja, Sukabumi',
    latitude: -6.9680,
    longitude: 106.4550,
  ),
  Beach(
    id: 'plengkung',
    name: 'Pantai Plengkung (G-Land), Banyuwangi',
    latitude: -8.7300,
    longitude: 114.3500,
  ),
  Beach(
    id: 'lakey',
    name: 'Pantai Lakey, Dompu',
    latitude: -8.8100,
    longitude: 118.4200,
  ),
];
