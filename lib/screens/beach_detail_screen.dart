import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/date_formatter.dart';
import '../logic/surf_evaluator.dart';
import '../models/beach.dart';
import '../models/hourly_forecast.dart';
import '../providers/beach_provider.dart';
import '../services/surf_api_service.dart';
import '../services/surf_repository.dart';
import '../widgets/beach_map_widget.dart';
import '../widgets/best_hour_card.dart';
import '../widgets/hourly_forecast_tile.dart';
import 'beach_form_screen.dart';

/// Halaman detail pantai berisi peta lokasi, jam terbaik hari ini,
/// waktu pembaruan terakhir, dan prakiraan per jam untuk hari ini serta besok.
class BeachDetailScreen extends StatefulWidget {
  const BeachDetailScreen({
    super.key,
    required this.beach,
    required this.repository,
  });

  final Beach beach;
  final SurfRepository repository;

  @override
  State<BeachDetailScreen> createState() => _BeachDetailScreenState();
}

class _BeachDetailScreenState extends State<BeachDetailScreen> {
  late Beach _currentBeach;
  BeachForecastResult? _result;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _currentBeach = widget.beach;
    _loadForecast();
  }

  Future<void> _loadForecast() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final BeachForecastResult result =
          await widget.repository.getForecast(_currentBeach);
      if (!mounted) return;
      setState(() {
        _result = result;
        _isLoading = false;
      });
    } on SurfApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan saat memuat data prakiraan.';
        _isLoading = false;
      });
    }
  }

  Future<void> _editBeach() async {
    final Beach? updated = await Navigator.of(context).push<Beach>(
      MaterialPageRoute<Beach>(
        builder: (_) => BeachFormScreen(beach: _currentBeach),
      ),
    );
    if (updated == null || !mounted) {
      return;
    }

    final bool coordsChanged = updated.latitude != _currentBeach.latitude ||
        updated.longitude != _currentBeach.longitude;

    setState(() {
      _currentBeach = updated;
      if (coordsChanged) {
        _result = null;
      }
    });

    if (coordsChanged) {
      await _loadForecast();
    }
  }

  Future<void> _confirmAndDeleteBeach() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus pantai ini?'),
          content: Text(
            'Pantai "${_currentBeach.name}" beserta data prakiraan '
            'tersimpannya akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    await context.read<BeachProvider>().deleteBeach(_currentBeach.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentBeach.name),
        actions: [
          IconButton(
            onPressed: _editBeach,
            tooltip: 'Ubah Pantai',
            icon: const Icon(Icons.edit),
          ),
          IconButton(
            onPressed: _confirmAndDeleteBeach,
            tooltip: 'Hapus Pantai',
            icon: const Icon(Icons.delete),
          ),
          IconButton(
            onPressed: _isLoading ? null : _loadForecast,
            tooltip: 'Perbarui Data',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading && _result == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat prakiraan ombak dan angin...'),
          ],
        ),
      );
    }

    if (_errorMessage != null && _result == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadForecast,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final BeachForecastResult result = _result!;
    final HourlyForecast? bestHour = findBestHourToday(result.forecasts);
    final Map<DateTime, List<HourlyForecast>> groupedByDay =
        _groupForecastsByDay(result.forecasts);

    return RefreshIndicator(
      onRefresh: _loadForecast,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Koordinat: ${_currentBeach.latitude.toStringAsFixed(4)}, '
            '${_currentBeach.longitude.toStringAsFixed(4)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 10),
          BeachMapWidget(
            key: ValueKey(
              '${_currentBeach.latitude},${_currentBeach.longitude}',
            ),
            beach: _currentBeach,
          ),
          const SizedBox(height: 12),
          if (result.isFromCache) ...[
            _OfflineBanner(errorMessage: result.errorMessage),
            const SizedBox(height: 10),
          ],
          _LastUpdatedRow(
            lastUpdated: result.lastUpdated,
            isFromCache: result.isFromCache,
          ),
          const SizedBox(height: 12),
          BestHourCard(bestHour: bestHour),
          const SizedBox(height: 16),
          for (final MapEntry<DateTime, List<HourlyForecast>> dayEntry
              in groupedByDay.entries) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                formatDayLabel(dayEntry.key),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            for (final HourlyForecast forecast in dayEntry.value)
              HourlyForecastTile(forecast: forecast),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Map<DateTime, List<HourlyForecast>> _groupForecastsByDay(
    List<HourlyForecast> forecasts,
  ) {
    final Map<DateTime, List<HourlyForecast>> grouped = {};
    for (final HourlyForecast forecast in forecasts) {
      final DateTime dayKey = DateTime(
        forecast.time.year,
        forecast.time.month,
        forecast.time.day,
      );
      grouped.putIfAbsent(dayKey, () => []).add(forecast);
    }
    return grouped;
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({this.errorMessage});

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off, color: Colors.amber.shade900, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Menampilkan data tersimpan terakhir. '
              '${errorMessage ?? 'Tidak ada koneksi internet.'}',
              style: TextStyle(
                color: Colors.amber.shade900,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LastUpdatedRow extends StatelessWidget {
  const _LastUpdatedRow({
    required this.lastUpdated,
    required this.isFromCache,
  });

  final DateTime lastUpdated;
  final bool isFromCache;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          isFromCache ? Icons.history : Icons.update,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Terakhir diperbarui: ${formatDateTime(lastUpdated)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
