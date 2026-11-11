// ═══════════════════════════════════════════════════════════════════════════════
// KONFIGURASI MINIGAME PET
// Sumber kebenaran ada di server: fungsi `mg_config()` di
// supabase/migrations/20261111000000_minigame_pet.sql.
// File ini menyalin angka yang sama untuk tampilan & mode demo.
// Kalau mengubah angka, ubah di KEDUA tempat.
// ═══════════════════════════════════════════════════════════════════════════════
import 'minigame_models.dart';

class MinigameConfig {
  MinigameConfig._();

  /// Ambang pesanan untuk dapat kotak harta (satuan ribuan, sama dengan
  /// `total_price` di tabel orders → 50 = Rp50.000).
  static const boxMinOrderK = 50;
  static const boxesPerOrder = 1;
  static const paidStatuses = ['selesai', 'dibayar'];

  static const startSlots = 5;
  static const cycle = Duration(hours: 3);

  static const pointRules = {
    PetTier.common: PointRule(min: 1, max: 100, skew: 1.0),
    PetTier.rare: PointRule(min: 1, max: 500, skew: 0.6),
    PetTier.legend: PointRule(min: 1, max: 1000, skew: 0.4),
  };

  static const boxDropRates = {
    PetTier.common: 70,
    PetTier.rare: 25,
    PetTier.legend: 5,
  };
  static const gachaDropRates = {
    PetTier.common: 70,
    PetTier.rare: 27,
    PetTier.legend: 3,
  };

  static const gachaCost1x = 500;
  static const gachaCost10x = 5000;
  static const pityLegend = 50;
}

class PointRule {
  final int min;
  final int max;
  final double skew;
  const PointRule({required this.min, required this.max, required this.skew});
}
