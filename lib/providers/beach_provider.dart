import 'package:flutter/foundation.dart';

import '../models/beach.dart';
import '../services/local_storage_service.dart';

/// Provider untuk mengelola daftar pantai favorit (CRUD) dan menyimpannya ke perangkat.
class BeachProvider extends ChangeNotifier {
  BeachProvider({LocalStorageService? storageService})
      : _storageService = storageService ?? LocalStorageService();

  final LocalStorageService _storageService;

  List<Beach> _beaches = [];
  bool _isLoading = false;

  /// Daftar pantai favorit yang sedang aktif (read-only dari luar provider).
  List<Beach> get beaches => List.unmodifiable(_beaches);

  /// Menandakan apakah data pantai sedang dimuat dari penyimpanan lokal.
  bool get isLoading => _isLoading;

  /// Memuat daftar pantai dari penyimpanan lokal.
  /// Jika belum pernah ada data tersimpan (null), gunakan data awal [favoriteBeaches].
  Future<void> load() async {
    _isLoading = true;
    notifyListeners();

    final List<Beach>? saved = await _storageService.loadBeaches();
    _beaches = saved ?? List<Beach>.from(favoriteBeaches);
    _isLoading = false;
    notifyListeners();
  }

  /// Menambahkan pantai baru ke daftar dan menyimpannya ke penyimpanan lokal.
  Future<void> addBeach(Beach beach) async {
    _beaches = [..._beaches, beach];
    await _storageService.saveBeaches(_beaches);
    notifyListeners();
  }

  /// Memperbarui data pantai berdasarkan id lalu menyimpannya ke penyimpanan lokal.
  Future<void> updateBeach(Beach updatedBeach) async {
    final int index = _beaches.indexWhere((b) => b.id == updatedBeach.id);
    if (index == -1) {
      return;
    }

    final List<Beach> updatedList = List<Beach>.from(_beaches);
    updatedList[index] = updatedBeach;
    _beaches = updatedList;
    await _storageService.saveBeaches(_beaches);
    notifyListeners();
  }

  /// Menghapus pantai berdasarkan id beserta data prakiraan tersimpannya.
  Future<void> deleteBeach(String id) async {
    _beaches = _beaches.where((b) => b.id != id).toList();
    await _storageService.saveBeaches(_beaches);
    await _storageService.deleteForecast(id);
    notifyListeners();
  }
}
