import 'package:flutter/material.dart';

import '../logic/date_formatter.dart';
import '../models/hourly_forecast.dart';
import 'condition_badge.dart';

/// Item daftar untuk satu baris prakiraan per jam.
class HourlyForecastTile extends StatelessWidget {
  const HourlyForecastTile({
    super.key,
    required this.forecast,
  });

  final HourlyForecast forecast;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(
                formatHour(forecast.time),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ombak: ${forecast.waveHeightMeters.toStringAsFixed(1)} m',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Angin: ${forecast.windSpeedKmh.toStringAsFixed(1)} km/jam',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ConditionBadge(condition: forecast.condition),
          ],
        ),
      ),
    );
  }
}
