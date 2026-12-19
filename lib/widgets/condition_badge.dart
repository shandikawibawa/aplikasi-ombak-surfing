import 'package:flutter/material.dart';

import '../logic/surf_evaluator.dart';

/// Badge warna untuk menampilkan penilaian kondisi surfing (Bagus / Sedang / Buruk).
class ConditionBadge extends StatelessWidget {
  const ConditionBadge({
    super.key,
    required this.condition,
  });

  final SurfCondition condition;

  @override
  Widget build(BuildContext context) {
    final (Color bgColor, Color textColor) = switch (condition) {
      SurfCondition.bagus => (Colors.green.shade100, Colors.green.shade900),
      SurfCondition.sedang => (Colors.amber.shade100, Colors.amber.shade900),
      SurfCondition.buruk => (Colors.red.shade100, Colors.red.shade900),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        condition.label,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
