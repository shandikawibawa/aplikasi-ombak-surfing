import 'package:flutter/material.dart';

import '../logic/date_formatter.dart';
import '../models/hourly_forecast.dart';
import 'condition_badge.dart';

/// Kartu ringkasan untuk menampilkan jam terbaik hari ini.
class BestHourCard extends StatelessWidget {
  const BestHourCard({
    super.key,
    required this.bestHour,
  });

  final HourlyForecast? bestHour;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      elevation: 1,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.wb_sunny_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Jam Terbaik Hari Ini',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (bestHour == null)
              Text(
                'Data jam terbaik untuk hari ini belum tersedia.',
                style: theme.textTheme.bodyMedium,
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pukul ${formatHour(bestHour!.time)}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ombak ${bestHour!.waveHeightMeters.toStringAsFixed(1)} m  •  '
                        'Angin ${bestHour!.windSpeedKmh.toStringAsFixed(1)} km/jam',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  ConditionBadge(condition: bestHour!.condition),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
