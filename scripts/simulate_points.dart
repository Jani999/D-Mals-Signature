// ignore_for_file: avoid_print
// Simulasi poin per tier (rumus bagian 9.2). Jalankan:
//   dart run scripts/simulate_points.dart
import 'dart:math';

import 'package:dmals_signature/minigame/minigame_logic.dart';
import 'package:dmals_signature/minigame/minigame_models.dart';

void main() {
  const n = 100000;
  final rng = Random(2026);
  for (final tier in PetTier.values) {
    final v = List.generate(n, (_) => MinigameLogic.rollPoints(tier, rng))
      ..sort();
    final mean = v.reduce((a, b) => a + b) / n;
    int p(double q) => v[(q * (n - 1)).round()];
    final small = v.where((x) => x < 10).length;
    print('${tier.label.padRight(6)} min=${v.first} max=${v.last} '
        'mean=${mean.toStringAsFixed(1)} p10=${p(.1)} p50=${p(.5)} '
        'p90=${p(.9)} p99=${p(.99)} <10=${(small / n * 100).toStringAsFixed(3)}% '
        '/hari(5 slot, 8 siklus)=${(mean * 5 * 8).round()}');
  }
}
