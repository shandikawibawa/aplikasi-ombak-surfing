import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../logic/surf_evaluator.dart';
import '../models/beach.dart';
import '../models/hourly_forecast.dart';
import '../providers/beach_provider.dart';
import '../services/surf_repository.dart';
import '../widgets/condition_badge.dart';
import 'beach_detail_screen.dart';
import 'beach_form_screen.dart';
import 'surf_guide_screen.dart';

/// Halaman utama yang menampilkan daftar pantai favorit dari [BeachProvider]
/// beserta penilaian kondisi surfing pada jam yang sedang berlangsung.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    this.nowProvider,
  });

  final SurfRepository repository;
  final DateTime Function()? nowProvider;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _maxConcurrentLoads = 2;

  final Map<String, _BeachItemState> _itemStates = {};
  final Queue<Beach> _pendingQueue = Queue<Beach>();
  int _activeLoads = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final BeachProvider beachProvider = context.watch<BeachProvider>();
    if (!beachProvider.isLoading) {
      _syncBeaches(beachProvider.beaches);
    }
  }

  void _syncBeaches(List<Beach> beaches) {
    final Set<String> currentIds = beaches.map((b) => b.id).toSet();
    _itemStates.removeWhere((id, _) => !currentIds.contains(id));
    _pendingQueue.removeWhere((b) => !currentIds.contains(b.id));

    for (final Beach beach in beaches) {
      final _BeachItemState? existing = _itemStates[beach.id];
      final bool coordsChanged = existing != null &&
          (existing.beach.latitude != beach.latitude ||
              existing.beach.longitude != beach.longitude);
      if (existing == null || coordsChanged) {
        _itemStates[beach.id] = _BeachItemState(
          beach: beach,
          isLoading: true,
        );
        _pendingQueue.removeWhere((b) => b.id == beach.id);
        _pendingQueue.add(beach);
      }
    }

    _drainQueue();
  }

  void _drainQueue() {
    while (_activeLoads < _maxConcurrentLoads && _pendingQueue.isNotEmpty) {
      final Beach nextBeach = _pendingQueue.removeFirst();
      _activeLoads++;
      _loadBeachForecast(nextBeach);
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
        if (_itemStates.containsKey(beach.id)) {
          _itemStates[beach.id] = _BeachItemState(
            beach: beach,
            isLoading: false,
            currentForecast: currentForecast,
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_itemStates.containsKey(beach.id)) {
          _itemStates[beach.id] = _BeachItemState(
            beach: beach,
            isLoading: false,
          );
        }
      });
    } finally {
      _activeLoads--;
      if (mounted) {
        _drainQueue();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BeachProvider beachProvider = context.watch<BeachProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Info Ombak untuk Surfing'),
        actions: [
          IconButton(
            tooltip: 'Panduan Kondisi',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SurfGuideScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Tambah Pantai',
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BeachFormScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _buildBody(theme, beachProvider),
    );
  }

  Widget _buildBody(ThemeData theme, BeachProvider beachProvider) {
    if (beachProvider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final List<Beach> beaches = beachProvider.beaches;
    if (beaches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Belum ada pantai favorit. Tekan + untuk menambah.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: beaches.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (BuildContext context, int index) {
        final Beach beach = beaches[index];
        final _BeachItemState itemState = _itemStates[beach.id] ??
            _BeachItemState(beach: beach, isLoading: false);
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
    required this.beach,
    required this.isLoading,
    this.currentForecast,
  });

  final Beach beach;
  final bool isLoading;
  final HourlyForecast? currentForecast;
}
