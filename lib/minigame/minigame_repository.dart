import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../rewards_service.dart';
import 'minigame_config.dart';
import 'minigame_logic.dart';
import 'minigame_models.dart';
import 'pet_catalog.g.dart';

/// Mode demo (data lokal, tanpa Supabase) untuk screenshot & uji UI:
/// `flutter run -d chrome --dart-define=MINIGAME_DEMO=true`
const kMinigameDemo = bool.fromEnvironment('MINIGAME_DEMO');

abstract class MinigameRepository {
  static MinigameRepository instance = kMinigameDemo
      ? LocalMinigameRepository.demo()
      : SupabaseMinigameRepository();

  /// Jumlah notifikasi belum dibaca (badge di menu).
  final unread = ValueNotifier<int>(0);

  Future<MinigameState> loadState();
  Future<PetGrant> claimBox(String boxId);
  Future<PointsClaim> claimPoints({String? userPetId});
  Future<void> setActive(String userPetId, bool active);
  Future<int> equipBest();
  Future<GachaOutcome> gacha(int count, String idempotencyKey);
  Future<Inbox> loadInbox();
  Future<void> markRead([List<String>? ids]);
  Future<void> refreshUnread();

  static String newIdempotencyKey() {
    final r = Random.secure();
    return List.generate(
        16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SUPABASE — semua aturan & RNG dijalankan di server (RPC mg_*)
// ═══════════════════════════════════════════════════════════════════════════════
class SupabaseMinigameRepository extends MinigameRepository {
  SupabaseClient get _sb => Supabase.instance.client;

  static const _errors = {
    'POIN_KURANG': 'Poin kamu belum cukup.',
    'BELUM_LOGIN': 'Kamu belum login.',
    'KOTAK_TIDAK_ADA': 'Kotak tidak ditemukan.',
    'KOTAK_SUDAH_DIBUKA': 'Kotak ini sudah dibuka.',
    'PET_TIDAK_ADA': 'Pet tidak ditemukan.',
    'SLOT_PENUH': 'Slot lahan sudah penuh. Simpan satu pet dulu, ya.',
  };

  Future<T> _rpc<T>(String fn, [Map<String, dynamic>? params]) async {
    try {
      return await _sb.rpc(fn, params: params) as T;
    } on PostgrestException catch (e) {
      // PGRST202/PGRST205 = fungsi/tabel belum ada → migrasi belum dijalankan.
      if (e.code == 'PGRST202' || e.code == 'PGRST205') {
        throw const MinigameException(
            'Minigame belum aktif di server. Admin perlu menjalankan migrasi '
            'database Minigame terlebih dahulu.');
      }
      final key = _errors.keys
          .firstWhere((k) => e.message.contains(k), orElse: () => '');
      throw MinigameException(_errors[key] ??
          'Ada kendala di server. Coba lagi sebentar lagi, ya.');
    } catch (_) {
      throw const MinigameException(
          'Koneksi bermasalah. Periksa internetmu lalu coba lagi.');
    }
  }

  @override
  Future<MinigameState> loadState() async {
    final j = Map<String, dynamic>.from(await _rpc<dynamic>('mg_state'));
    final state = MinigameState(
      serverNow: DateTime.parse(j['server_now']).toUtc(),
      fetchedAt: DateTime.now(),
      balance: (j['balance'] as num).toInt(),
      slots: (j['slots'] as num).toInt(),
      pullsSinceLegend: (j['pulls_since_legend'] as num).toInt(),
      pets: (j['pets'] as List)
          .map((e) => OwnedPet.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
    RewardsService.instance.balance.value = state.balance;
    return state;
  }

  @override
  Future<PetGrant> claimBox(String boxId) async {
    final j = await _rpc<dynamic>('mg_claim_box', {'p_box_id': boxId});
    await refreshUnread();
    return PetGrant.fromJson(Map<String, dynamic>.from(j));
  }

  @override
  Future<PointsClaim> claimPoints({String? userPetId}) async {
    final j = Map<String, dynamic>.from(
        await _rpc<dynamic>('mg_claim_points', {'p_user_pet_id': userPetId}));
    final claim = PointsClaim(
      total: (j['total'] as num).toInt(),
      balance: (j['balance'] as num).toInt(),
      perPet: {
        for (final i in (j['items'] as List))
          i['user_pet_id'].toString(): (i['points'] as num).toInt()
      },
    );
    RewardsService.instance.balance.value = claim.balance;
    return claim;
  }

  @override
  Future<void> setActive(String userPetId, bool active) async {
    await _rpc<dynamic>(
        'mg_set_active', {'p_user_pet_id': userPetId, 'p_active': active});
  }

  @override
  Future<int> equipBest() async {
    final j = await _rpc<dynamic>('mg_equip_best');
    return (j['equipped'] as num).toInt();
  }

  @override
  Future<GachaOutcome> gacha(int count, String idempotencyKey) async {
    final j = Map<String, dynamic>.from(await _rpc<dynamic>(
        'mg_gacha', {'p_count': count, 'p_key': idempotencyKey}));
    final out = GachaOutcome(
      balance: (j['balance'] as num).toInt(),
      results: (j['results'] as List)
          .map((e) => PetGrant.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
    RewardsService.instance.balance.value = out.balance;
    return out;
  }

  @override
  Future<Inbox> loadInbox() async {
    try {
      final uid = _sb.auth.currentUser?.id;
      if (uid == null) throw const MinigameException('Kamu belum login.');
      final results = await Future.wait([
        _sb
            .from('notifications')
            .select()
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(50),
        _sb.from('pet_boxes').select().eq('user_id', uid),
      ]);
      final notifs = (results[0] as List)
          .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      unread.value = notifs.where((n) => !n.isRead).length;
      return Inbox(notifs, {
        for (final b in (results[1] as List))
          b['id'].toString(): PetBox.fromJson(Map<String, dynamic>.from(b))
      });
    } on MinigameException {
      rethrow;
    } catch (_) {
      throw const MinigameException(
          'Notifikasi belum bisa dimuat. Coba lagi sebentar lagi, ya.');
    }
  }

  @override
  Future<void> markRead([List<String>? ids]) async {
    await _rpc<dynamic>('mg_mark_notifications_read', {'p_ids': ids});
    await refreshUnread();
  }

  @override
  Future<void> refreshUnread() async {
    final uid = _sb.auth.currentUser?.id;
    if (uid == null) {
      unread.value = 0;
      return;
    }
    try {
      final rows = await _sb
          .from('notifications')
          .select('id')
          .eq('user_id', uid)
          .isFilter('read_at', null);
      unread.value = (rows as List).length;
    } catch (_) {
      // Badge bersifat tambahan; biarkan nilai lama bila gagal.
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// LOKAL — memakai MinigameLogic yang sama; untuk test & mode demo
// ═══════════════════════════════════════════════════════════════════════════════
class LocalMinigameRepository extends MinigameRepository {
  final Random rng;
  DateTime Function() clock;
  int balance;
  int pullsSinceLegend = 0;
  final List<OwnedPet> pets = [];
  final Map<String, PetBox> boxes = {};
  final List<AppNotification> notifications = [];
  final Map<String, GachaOutcome> _requests = {};
  final Set<String> _orders = {};
  int _seq = 0;

  LocalMinigameRepository(
      {Random? rng, DateTime Function()? clock, this.balance = 0})
      : rng = rng ?? Random(),
        clock = clock ?? (() => DateTime.now().toUtc());

  /// Data contoh: 4 pet aktif (2 siap klaim), beberapa di penyimpanan,
  /// dan 3 kotak harta (Common, Rare, Legend) di notifikasi.
  factory LocalMinigameRepository.demo() {
    final r = LocalMinigameRepository(rng: Random(7), balance: 12450);
    final now = r.clock();
    void add(String slug, {int? slot, Duration ago = Duration.zero}) {
      final sp = kPetCatalog.firstWhere((p) => p.slug == slug);
      r.pets.add(OwnedPet(
        id: 'p${r._seq++}',
        species: sp,
        active: slot != null,
        slotIndex: slot,
        cycleStartedAt: slot != null ? now.subtract(ago) : null,
        obtainedFrom: 'box',
        createdAt: now.subtract(Duration(days: r._seq)),
      ));
    }

    add('brionaga', slot: 0, ago: const Duration(hours: 3, minutes: 5));
    add('kroci', slot: 1, ago: const Duration(minutes: 48));
    add('tawarin', slot: 2, ago: const Duration(hours: 4));
    add('mocacing', slot: 3, ago: const Duration(hours: 1, minutes: 10));
    add('tawarin');
    add('kejumi');
    add('mochilon');
    for (final (i, t)
        in [PetTier.legend, PetTier.rare, PetTier.common].indexed) {
      r.recordOrder(
          orderId: 'demo-$i', totalPriceK: 60, status: 'selesai', tier: t);
    }
    r.unread.value = r.notifications.where((n) => !n.isRead).length;
    return r;
  }

  /// Setara trigger `mg_on_order_paid` di server.
  void recordOrder(
      {required String orderId,
      required int totalPriceK,
      required String status,
      PetTier? tier}) {
    final n =
        MinigameLogic.boxesForOrder(totalPriceK: totalPriceK, status: status);
    for (var i = 1; i <= n; i++) {
      final key = '$orderId#$i';
      if (!_orders.add(key)) continue; // idempoten per pesanan
      final t =
          tier ?? MinigameLogic.rollTier(MinigameConfig.boxDropRates, rng);
      final id = 'box${_seq++}';
      boxes[id] = PetBox(id: id, tier: t, claimed: false);
      notifications.insert(
          0,
          AppNotification(
            id: 'n${_seq++}',
            type: 'reward_box',
            title: 'Kotak harta untukmu!',
            body:
                "Terima kasih sudah belanja di D'mals Signature. Buka kotaknya dan temukan pet barumu.",
            payload: {'box_id': id, 'tier': t.name, 'order_id': orderId},
            createdAt: clock().subtract(Duration(minutes: _seq * 7)),
          ));
    }
  }

  int? _freeSlot() {
    final used = pets.where((p) => p.active).map((p) => p.slotIndex).toSet();
    for (var s = 0; s < MinigameConfig.startSlots; s++) {
      if (!used.contains(s)) return s;
    }
    return null;
  }

  PetGrant _grant(PetTier tier, String from) {
    final pool = kPetCatalog.where((p) => p.tier == tier).toList();
    final sp = pool[rng.nextInt(pool.length)];
    final slot = _freeSlot();
    final pet = OwnedPet(
      id: 'p${_seq++}',
      species: sp,
      active: slot != null,
      slotIndex: slot,
      cycleStartedAt: slot != null ? clock() : null,
      obtainedFrom: from,
      createdAt: clock(),
    );
    pets.add(pet);
    return PetGrant(userPetId: pet.id, species: sp, equipped: pet.active);
  }

  void _replace(OwnedPet p) => pets[pets.indexWhere((e) => e.id == p.id)] = p;

  @override
  Future<MinigameState> loadState() async {
    RewardsService.instance.balance.value = balance;
    return MinigameState(
      serverNow: clock(),
      fetchedAt: DateTime.now(),
      balance: balance,
      slots: MinigameConfig.startSlots,
      pullsSinceLegend: pullsSinceLegend,
      pets: List.of(pets),
    );
  }

  @override
  Future<PetGrant> claimBox(String boxId) async {
    final b = boxes[boxId];
    if (b == null) throw const MinigameException('Kotak tidak ditemukan.');
    if (b.claimed) throw const MinigameException('Kotak ini sudah dibuka.');
    final g = _grant(b.tier, 'box');
    boxes[boxId] =
        PetBox(id: b.id, tier: b.tier, claimed: true, petId: g.species.id);
    final i = notifications.indexWhere((n) => n.payload['box_id'] == boxId);
    if (i >= 0) _markOne(i);
    await refreshUnread();
    return g;
  }

  @override
  Future<PointsClaim> claimPoints({String? userPetId}) async {
    final now = clock();
    final per = <String, int>{};
    for (final p in List.of(pets)) {
      if (userPetId != null && p.id != userPetId) continue;
      if (!MinigameLogic.isReady(p, now)) continue;
      per[p.id] = MinigameLogic.rollPoints(p.species.tier, rng);
      _replace(p.copyWith(cycleStartedAt: now));
    }
    final total = per.values.fold<int>(0, (s, v) => s + v);
    balance += total;
    RewardsService.instance.balance.value = balance;
    return PointsClaim(total: total, perPet: per, balance: balance);
  }

  @override
  Future<void> setActive(String userPetId, bool active) async {
    final p = pets.firstWhere((e) => e.id == userPetId,
        orElse: () => throw const MinigameException('Pet tidak ditemukan.'));
    if (p.active == active) return;
    if (active) {
      final slot = _freeSlot();
      if (slot == null) {
        throw const MinigameException(
            'Slot lahan sudah penuh. Simpan satu pet dulu, ya.');
      }
      _replace(
          p.copyWith(active: true, slotIndex: slot, cycleStartedAt: clock()));
    } else {
      await claimPoints(userPetId: p.id);
      _replace(pets.firstWhere((e) => e.id == p.id).copyWith(active: false));
    }
  }

  @override
  Future<int> equipBest() async {
    final candidates = pets.where((p) => !p.active).toList()
      ..sort((a, b) {
        final t = b.species.tier.index.compareTo(a.species.tier.index);
        return t != 0 ? t : a.createdAt.compareTo(b.createdAt);
      });
    var n = 0;
    for (final p in candidates) {
      if (_freeSlot() == null) break;
      await setActive(p.id, true);
      n++;
    }
    return n;
  }

  @override
  Future<GachaOutcome> gacha(int count, String idempotencyKey) async {
    final prior = _requests[idempotencyKey];
    if (prior != null) return prior;
    final cost = MinigameLogic.gachaCost(count);
    if (balance < cost) throw const MinigameException('Poin kamu belum cukup.');
    balance -= cost;
    final roll = MinigameLogic.rollGacha(count, pullsSinceLegend, rng);
    pullsSinceLegend = roll.pullsSinceLegend;
    final out = GachaOutcome(
      results: [for (final t in roll.tiers) _grant(t, 'gacha')],
      balance: balance,
    );
    _requests[idempotencyKey] = out;
    RewardsService.instance.balance.value = balance;
    return out;
  }

  @override
  Future<Inbox> loadInbox() async {
    await refreshUnread();
    return Inbox(List.of(notifications), Map.of(boxes));
  }

  void _markOne(int i) {
    final n = notifications[i];
    if (n.isRead) return;
    notifications[i] = AppNotification(
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      payload: n.payload,
      readAt: clock(),
      createdAt: n.createdAt,
    );
  }

  @override
  Future<void> markRead([List<String>? ids]) async {
    for (var i = 0; i < notifications.length; i++) {
      if (ids == null || ids.contains(notifications[i].id)) _markOne(i);
    }
    await refreshUnread();
  }

  @override
  Future<void> refreshUnread() async {
    unread.value = notifications.where((n) => !n.isRead).length;
  }
}
