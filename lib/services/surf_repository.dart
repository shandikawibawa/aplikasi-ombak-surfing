import '../models/beach.dart';
import '../models/hourly_forecast.dart';
import 'local_storage_service.dart';
import 'surf_api_service.dart';

/// Mengelola pengambilan data dari API serta fallback ke data tersimpan lokal
/// apabila perangkat tidak memiliki koneksi internet atau terjadi error jaringan.
class SurfRepository {
  SurfRepository({
    SurfApiService? apiService,
    LocalStorageService? storageService,
  })  : _apiService = apiService ?? SurfApiService(),
        _storageService = storageService ?? LocalStorageService();

  final SurfApiService _apiService;
  final LocalStorageService _storageService;

  Future<BeachForecastResult> getForecast(Beach beach) async {
    try {
      final List<HourlyForecast> forecasts =
          await _apiService.fetchForecast(beach);
      final DateTime now = DateTime.now();

      try {
        await _storageService.saveForecast(
          beachId: beach.id,
          forecasts: forecasts,
          lastUpdated: now,
        );
      } catch (_) {
        // Kegagalan menulis cache lokal tidak boleh membatalkan data online.
      }

      return BeachForecastResult(
        forecasts: forecasts,
        lastUpdated: now,
        isFromCache: false,
      );
    } on SurfApiException catch (apiError) {
      final CachedBeachForecast? cached =
          await _storageService.loadForecast(beach.id);
      if (cached != null) {
        return BeachForecastResult(
          forecasts: cached.forecasts,
          lastUpdated: cached.lastUpdated,
          isFromCache: true,
          errorMessage: apiError.message,
        );
      }
      rethrow;
    }
  }
}
