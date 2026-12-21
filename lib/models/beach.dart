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

  /// Mengubah objek Beach menjadi Map untuk disimpan ke penyimpanan lokal (JSON).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Membuat objek Beach dari Map hasil pembacaan penyimpanan lokal.
  factory Beach.fromMap(Map<String, dynamic> map) {
    return Beach(
      id: map['id'] as String,
      name: map['name'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}

/// Daftar pantai favorit awal yang dipakai jika belum ada data tersimpan di perangkat.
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
