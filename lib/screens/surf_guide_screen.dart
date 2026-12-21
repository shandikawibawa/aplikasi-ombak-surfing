import 'package:flutter/material.dart';

import '../logic/surf_evaluator.dart';
import '../widgets/condition_badge.dart';

/// Layar panduan yang menjelaskan kriteria penilaian kondisi surfing
/// dan sumber data prakiraan yang digunakan aplikasi.
class SurfGuideScreen extends StatelessWidget {
  const SurfGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan Kondisi'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Kriteria Penilaian Surfing',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const _CriterionCard(
            condition: SurfCondition.bagus,
            description:
                'Tinggi ombak 1,0 sampai 2,5 meter (inklusif) DAN kecepatan '
                'angin di bawah 15 km/jam.',
          ),
          const SizedBox(height: 8),
          const _CriterionCard(
            condition: SurfCondition.sedang,
            description:
                'Bukan kondisi Bagus, tetapi tinggi ombak 0,5 sampai 3,0 meter '
                '(inklusif) DAN kecepatan angin di bawah 25 km/jam.',
          ),
          const SizedBox(height: 8),
          const _CriterionCard(
            condition: SurfCondition.buruk,
            description:
                'Selain dua kondisi di atas (ombak terlalu kecil/besar atau '
                'angin terlalu kencang).',
          ),
          const SizedBox(height: 20),
          Text(
            'Aturan Jam Terbaik Hari Ini',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Aplikasi memilih jam pada hari ini dengan kondisi terbaik '
                '(Bagus > Sedang > Buruk). Jika ada beberapa jam dengan '
                'kondisi yang sama, jam yang paling pagi akan dipilih.',
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Sumber Data Prakiraan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4)),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• Open-Meteo Marine: data tinggi ombak (meter).'),
                  SizedBox(height: 6),
                  Text('• Open-Meteo Forecast: data kecepatan angin (km/jam).'),
                  SizedBox(height: 6),
                  Text(
                    '• Data terakhir disimpan di perangkat agar tetap bisa '
                    'dilihat saat tidak ada koneksi internet.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CriterionCard extends StatelessWidget {
  const _CriterionCard({
    required this.condition,
    required this.description,
  });

  final SurfCondition condition;
  final String description;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConditionBadge(condition: condition),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                description,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
