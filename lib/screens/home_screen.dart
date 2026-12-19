import 'package:flutter/material.dart';

import '../logic/surf_evaluator.dart';
import '../models/beach.dart';
import '../models/hourly_forecast.dart';
import '../services/surf_repository.dart';
import '../widgets/condition_badge.dart';
import 'beach_detail_screen.dart';

/// Halaman utama yang menampilkan daftar pantai favorit beserta penilaian
/// kondisi surfing pada jam yang sedang berlangsung.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    this.beaches = favoriteBeaches,
    this.nowProvider,
  });

  final SurfRepository repository;
  final List<Beach> beaches;
  final DateTime Function()? nowProvider;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Map<String, _BeachItemState> _itemStates = {};

  @override
  void initState() {
    super.initState();
    for (final Beach beach in widget.beaches) {
      _itemStates[beach.id] = const _BeachItemState(isLoading: true);
      _loadBeachForecast(beach);
    }
  }

  Future<void> _loadBeachForecast(Beach beach) async {
    try {
      final BeachForecastResult result =
          await widget.repository.getForecast(beach);
      if (!mounted) return;
      final DateTime now = (widget.nowProvider ?? DateTime.now)();
      final HourlyForecast? currentForecast = findCurrentHourForecast(
        result.forecasts,
        referenceTime: now,
      );
      setState(() {
        _itemStates[beach.id] = _BeachItemState(
          isLoading: false,
          currentForecast: currentForecast,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _itemStates[beach.id] = const _BeachItemState(isLoading: false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Info Ombak untuk Surfing'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: widget.beaches.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (BuildContext context, int index) {
          final Beach beach = widget.beaches[index];
          final _BeachItemState itemState =
              _itemStates[beach.id] ?? const _BeachItemState(isLoading: false);
          final HourlyForecast? current = itemState.currentForecast;
          final SurfCondition? currentCondition = current == null
              ? null
              : evaluateSurfCondition(
                  waveHeightMeters: current.waveHeightMeters,
                  windSpeedKmh: current.windSpeedKmh,
                );

          return Card(
            elevation: 1,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.waves,
                  color: theme.colorScheme.primary,
                ),
              ),
              title: Text(
                beach.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lintang: ${beach.latitude.toStringAsFixed(4)}, '
                      'Bujur: ${beach.longitude.toStringAsFixed(4)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _buildConditionDetails(
                      theme: theme,
                      isLoading: itemState.isLoading,
                      current: current,
                    ),
                  ],
                ),
              ),
              trailing: _buildTrailing(
                isLoading: itemState.isLoading,
                condition: currentCondition,
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BeachDetailScreen(
                      beach: beach,
                      repository: widget.repository,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildConditionDetails({
    required ThemeData theme,
    required bool isLoading,
    required HourlyForecast? current,
  }) {
    if (isLoading) {
      return Text(
        'Memuat kondisi saat ini...',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (current == null) {
      return Text(
        'Belum ada data',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Text(
      'Ombak ${current.waveHeightMeters.toStringAsFixed(1)} m  •  '
      'Angin ${current.windSpeedKmh.toStringAsFixed(1)} km/jam',
      style: theme.textTheme.bodyMedium,
    );
  }

  Widget _buildTrailing({
    required bool isLoading,
    required SurfCondition? condition,
  }) {
    if (isLoading) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 8),
          Icon(Icons.chevron_right),
        ],
      );
    }

    if (condition != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConditionBadge(condition: condition),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      );
    }

    return const Icon(Icons.chevron_right);
  }
}

class _BeachItemState {
  const _BeachItemState({
    required this.isLoading,
    this.currentForecast,
  });

  final bool isLoading;
  final HourlyForecast? currentForecast;
}
