// Aturan inti minigame dalam Dart murni. Server (SQL) memakai aturan yang
// sama; versi Dart ini dipakai untuk test, simulasi, dan mode demo.
import 'dart:math';

import 'minigame_config.dart';
import 'minigame_models.dart';

class MinigameLogic {
  MinigameLogic._();

  /// poin = min + floor((maks - min + 1) * u^skew), u ∈ [0,1)
  static int rollPoints(PetTier tier, Random rng) {
    final r = tier.rule;
    final u = rng.nextDouble();
    final v = r.min + ((r.max - r.min + 1) * pow(u, r.skew)).floor();
    return v.clamp(r.min, r.max);
  }

  static PetTier rollTier(Map<PetTier, int> weights, Random rng) {
    final total = weights.values.fold<int>(0, (s, w) => s + w);
    final roll = rng.nextInt(total);
    final legend = weights[PetTier.legend] ?? 0;
    final rare = weights[PetTier.rare] ?? 0;
    if (roll < legend) return PetTier.legend;
    if (roll < legend + rare) return PetTier.rare;
    return PetTier.common;
  }

  /// Jumlah kotak untuk pesanan. 0 jika belum dibayar atau di bawah ambang.
  static int boxesForOrder({required int totalPriceK, required String status}) {
    if (!MinigameConfig.paidStatuses.contains(status)) return 0;
    if (totalPriceK < MinigameConfig.boxMinOrderK) return 0;
    return MinigameConfig.boxesPerOrder;
  }

  static int gachaCost(int count) => switch (count) {
        1 => MinigameConfig.gachaCost1x,
        10 => MinigameConfig.gachaCost10x,
        _ => throw ArgumentError('count harus 1 atau 10'),
      };

  /// Undi tier untuk [count] tarikan dengan pity & jaminan 10x.
  /// Mengembalikan tier dan counter pity yang baru.
  static ({List<PetTier> tiers, int pullsSinceLegend}) rollGacha(
      int count, int pullsSinceLegend, Random rng) {
    var counter = pullsSinceLegend;
    final tiers = <PetTier>[];
    for (var i = 0; i < count; i++) {
      counter++;
      final t = counter >= MinigameConfig.pityLegend
          ? PetTier.legend
          : rollTier(MinigameConfig.gachaDropRates, rng);
      if (t == PetTier.legend) counter = 0;
      tiers.add(t);
    }
    if (count == 10 && tiers.every((t) => t == PetTier.common)) {
      tiers[9] = PetTier.rare;
    }
    return (tiers: tiers, pullsSinceLegend: counter);
  }

  static DateTime? cycleEnd(OwnedPet p) =>
      p.cycleStartedAt?.add(MinigameConfig.cycle);

  static bool isReady(OwnedPet p, DateTime now) {
    final end = cycleEnd(p);
    return p.active && end != null && !now.isBefore(end);
  }

  static Duration remaining(OwnedPet p, DateTime now) {
    final end = cycleEnd(p);
    if (end == null) return Duration.zero;
    final d = end.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  /// Format hitung mundur: "2j 12m", "45m", "30d".
  static String formatRemaining(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}j ${m}m';
    if (m > 0) return '${m}m';
    return '${d.inSeconds}d';
  }
}
