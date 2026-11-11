import 'dart:math';

import 'package:dmals_signature/minigame/minigame_config.dart';
import 'package:dmals_signature/minigame/minigame_logic.dart';
import 'package:dmals_signature/minigame/minigame_models.dart';
import 'package:dmals_signature/minigame/minigame_repository.dart';
import 'package:dmals_signature/minigame/pet_catalog.g.dart';
import 'package:flutter_test/flutter_test.dart';

/// RNG yang selalu memberi hasil "Common" (angka terbesar).
class _AlwaysCommon implements Random {
  @override
  int nextInt(int max) => max - 1;
  @override
  double nextDouble() => .5;
  @override
  bool nextBool() => false;
}

void main() {
  group('Katalog', () {
    test('20 pet: 10 Common, 5 Rare, 5 Legend, slug & nama unik', () {
      expect(kPetCatalog.length, 20);
      int count(PetTier t) => kPetCatalog.where((p) => p.tier == t).length;
      expect(count(PetTier.common), 10);
      expect(count(PetTier.rare), 5);
      expect(count(PetTier.legend), 5);
      expect(kPetCatalog.map((p) => p.slug).toSet().length, 20);
      expect(kPetCatalog.map((p) => p.name).toSet().length, 20);
    });
  });

  group('Poin acak per tier (100.000 undian)', () {
    for (final tier in PetTier.values) {
      test(tier.label, () {
        final rng = Random(42);
        final rule = tier.rule;
        var sum = 0;
        var small = 0;
        for (var i = 0; i < 100000; i++) {
          final v = MinigameLogic.rollPoints(tier, rng);
          expect(v, inInclusiveRange(rule.min, rule.max));
          sum += v;
          if (v < 10) small++;
        }
        final mean = sum / 100000;
        switch (tier) {
          case PetTier.common:
            expect(mean, closeTo(50, 2));
          case PetTier.rare:
            expect(mean, closeTo(313, 5));
          case PetTier.legend:
            expect(mean, closeTo(715, 8));
            expect(small / 100000, lessThan(0.0001));
        }
      });
    }

    test('rata-rata berurutan Common < Rare < Legend', () {
      double mean(PetTier t) {
        final rng = Random(1);
        var s = 0;
        for (var i = 0; i < 20000; i++) {
          s += MinigameLogic.rollPoints(t, rng);
        }
        return s / 20000;
      }

      expect(mean(PetTier.common), lessThan(mean(PetTier.rare)));
      expect(mean(PetTier.rare), lessThan(mean(PetTier.legend)));
    });
  });

  group('Kotak harta dari pesanan', () {
    test('ambang Rp50.000 dan status dibayar/selesai', () {
      expect(
          MinigameLogic.boxesForOrder(totalPriceK: 50, status: 'selesai'), 1);
      expect(
          MinigameLogic.boxesForOrder(totalPriceK: 49, status: 'selesai'), 0);
      expect(
          MinigameLogic.boxesForOrder(totalPriceK: 120, status: 'dibayar'), 1);
      expect(MinigameLogic.boxesForOrder(totalPriceK: 120, status: 'batal'), 0);
      expect(
          MinigameLogic.boxesForOrder(totalPriceK: 120, status: 'diproses'), 0);
    });

    test('idempoten: satu pesanan maksimal satu kotak', () {
      final repo = LocalMinigameRepository(rng: Random(3));
      repo.recordOrder(orderId: 'A', totalPriceK: 60, status: 'selesai');
      repo.recordOrder(orderId: 'A', totalPriceK: 60, status: 'selesai');
      repo.recordOrder(orderId: 'B', totalPriceK: 30, status: 'selesai');
      expect(repo.boxes.length, 1);
      expect(repo.notifications.length, 1);
    });

    test('kotak tidak bisa di-claim dua kali', () async {
      final repo = LocalMinigameRepository(rng: Random(3));
      repo.recordOrder(
          orderId: 'A', totalPriceK: 60, status: 'selesai', tier: PetTier.rare);
      final id = repo.boxes.keys.single;
      final g = await repo.claimBox(id);
      expect(g.species.tier, PetTier.rare);
      expect(g.equipped, isTrue); // slot masih kosong → langsung dipasang
      expect(repo.unread.value, 0);
      await expectLater(repo.claimBox(id), throwsA(isA<MinigameException>()));
      expect(repo.pets.length, 1);
    });
  });

  group('Siklus 3 jam', () {
    test('belum selesai → 0 poin; selesai → poin; tidak menumpuk', () async {
      var now = DateTime.utc(2026, 11, 11, 8);
      final repo = LocalMinigameRepository(rng: Random(5), clock: () => now);
      repo.recordOrder(
          orderId: 'A',
          totalPriceK: 60,
          status: 'selesai',
          tier: PetTier.legend);
      await repo.claimBox(repo.boxes.keys.single);

      now = now.add(const Duration(hours: 2, minutes: 59));
      expect((await repo.claimPoints()).total, 0);

      now = now.add(const Duration(minutes: 1));
      final first = await repo.claimPoints();
      expect(first.total, inInclusiveRange(1, 1000));
      expect(repo.balance, first.total);

      // 9 jam tanpa klaim tetap hanya 1 siklus
      now = now.add(const Duration(hours: 9));
      final second = await repo.claimPoints();
      expect(second.perPet.length, 1);
      expect((await repo.claimPoints()).total, 0);
      expect(repo.pets.single.cycleStartedAt, now);
    });

    test('format hitung mundur', () {
      expect(
          MinigameLogic.formatRemaining(const Duration(hours: 2, minutes: 12)),
          '2j 12m');
      expect(MinigameLogic.formatRemaining(const Duration(minutes: 5)), '5m');
    });
  });

  group('Slot & penyimpanan', () {
    test('pet ke-6 masuk penyimpanan, pasang ditolak saat penuh', () async {
      final repo = LocalMinigameRepository(rng: Random(9));
      for (var i = 0; i < 6; i++) {
        repo.recordOrder(orderId: '$i', totalPriceK: 60, status: 'selesai');
      }
      for (final id in repo.boxes.keys.toList()) {
        await repo.claimBox(id);
      }
      final st = await repo.loadState();
      expect(st.active.length, MinigameConfig.startSlots);
      expect(st.storage.length, 1);
      await expectLater(repo.setActive(st.storage.single.id, true),
          throwsA(isA<MinigameException>()));
      await repo.setActive(st.active.first.id, false);
      expect(await repo.equipBest(), 1);
    });
  });

  group('Gacha', () {
    test('saldo kurang ditolak, saldo tidak berubah', () async {
      final repo = LocalMinigameRepository(balance: 499);
      await expectLater(
          repo.gacha(1, 'key-00000001'), throwsA(isA<MinigameException>()));
      expect(repo.balance, 499);
      expect(repo.pets, isEmpty);
    });

    test('idempotency key: permintaan ganda hanya memotong sekali', () async {
      final repo = LocalMinigameRepository(balance: 1000, rng: Random(1));
      final a = await repo.gacha(1, 'key-00000002');
      final b = await repo.gacha(1, 'key-00000002');
      expect(identical(a, b), isTrue);
      expect(repo.balance, 500);
      expect(repo.pets.length, 1);
    });

    test('pity: tarikan ke-50 tanpa Legend pasti Legend, lalu reset', () {
      final r = MinigameLogic.rollGacha(1, 49, _AlwaysCommon());
      expect(r.tiers.single, PetTier.legend);
      expect(r.pullsSinceLegend, 0);

      final all = MinigameLogic.rollGacha(10, 45, _AlwaysCommon());
      expect(all.tiers[4], PetTier.legend); // tarikan ke-50
      expect(all.pullsSinceLegend, 5);
    });

    test('jaminan 10x: minimal 1 Rare', () {
      final r = MinigameLogic.rollGacha(10, 0, _AlwaysCommon());
      expect(r.tiers.where((t) => t != PetTier.common), isNotEmpty);
      expect(r.tiers.last, PetTier.rare);
      expect(r.pullsSinceLegend, 10);
    });

    test('10x memotong 5.000 poin dan memberi 10 pet', () async {
      final repo = LocalMinigameRepository(balance: 6000, rng: Random(2));
      final out = await repo.gacha(10, 'key-00000003');
      expect(out.results.length, 10);
      expect(repo.balance, 1000);
      expect(out.results.where((g) => g.species.tier != PetTier.common),
          isNotEmpty);
    });
  });
}
