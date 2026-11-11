import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

final _sb = Supabase.instance.client;

// ═══════════════════════════════════════════════════════════════════════════════
// KONSTANTA RUMUS POIN
// 100 poin = Rp 1k  →  1 poin = Rp 10
// priceValue di app ini dalam satuan "ribuan" (mis. 22 = Rp 22k)
// jadi: poin = totalPrice(ribuan) * 100
// ═══════════════════════════════════════════════════════════════════════════════
const int kPointsPerThousand = 100;

// Tiket gacha didapat 1 per checkout (bukan per produk)
const int kGachaTicketsPerOrder = 1;

// ═══════════════════════════════════════════════════════════════════════════════
// MODELS
// ═══════════════════════════════════════════════════════════════════════════════

class PointsHistoryEntry {
  final String id;
  final String type; // earn_order | earn_gacha | redeem_voucher | adjustment
  final int amount;
  final int balanceAfter;
  final String? referenceId;
  final String? description;
  final DateTime createdAt;

  PointsHistoryEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    this.referenceId,
    this.description,
    required this.createdAt,
  });

  factory PointsHistoryEntry.fromJson(Map<String, dynamic> j) =>
      PointsHistoryEntry(
        id: j['id'].toString(),
        type: j['type'] ?? 'adjustment',
        amount: j['amount'] ?? 0,
        balanceAfter: j['balance_after'] ?? 0,
        referenceId: j['reference_id'],
        description: j['description'],
        createdAt: DateTime.parse(j['created_at']),
      );
}

class VoucherModel {
  final String id;
  final String title;
  final String? description;
  final int discountPercent;
  final int pointsCost;
  final int minPurchase;

  VoucherModel({
    required this.id,
    required this.title,
    this.description,
    required this.discountPercent,
    required this.pointsCost,
    required this.minPurchase,
  });

  factory VoucherModel.fromJson(Map<String, dynamic> j) => VoucherModel(
        id: j['id'].toString(),
        title: j['title'] ?? '',
        description: j['description'],
        discountPercent: j['discount_percent'] ?? 0,
        pointsCost: j['points_cost'] ?? 0,
        minPurchase: j['min_purchase'] ?? 0,
      );
}

class UserVoucherModel {
  final String id;
  final String voucherId;
  final String title;
  final int discountPercent;
  final int minPurchase;
  final int pointsSpent;
  final String status; // aktif | terpakai | kedaluwarsa
  final String code;
  final DateTime redeemedAt;
  final DateTime? usedAt;
  final DateTime expiresAt;

  UserVoucherModel({
    required this.id,
    required this.voucherId,
    required this.title,
    required this.discountPercent,
    required this.minPurchase,
    required this.pointsSpent,
    required this.status,
    required this.code,
    required this.redeemedAt,
    this.usedAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isUsable => status == 'aktif' && !isExpired;

  factory UserVoucherModel.fromJson(Map<String, dynamic> j) =>
      UserVoucherModel(
        id: j['id'].toString(),
        voucherId: j['voucher_id'].toString(),
        title: j['title'] ?? '',
        discountPercent: j['discount_percent'] ?? 0,
        minPurchase: j['min_purchase'] ?? 0,
        pointsSpent: j['points_spent'] ?? 0,
        status: j['status'] ?? 'aktif',
        code: j['code'] ?? '',
        redeemedAt: DateTime.parse(j['redeemed_at']),
        usedAt: j['used_at'] != null ? DateTime.parse(j['used_at']) : null,
        expiresAt: DateTime.parse(j['expires_at']),
      );
}

class GachaPrizeModel {
  final String id;
  final String label;
  final String emoji;
  final int pointsValue;
  final bool isZonk;
  final int weight;
  final String colorHex;
  final int sortOrder;

  GachaPrizeModel({
    required this.id,
    required this.label,
    required this.emoji,
    required this.pointsValue,
    required this.isZonk,
    required this.weight,
    required this.colorHex,
    required this.sortOrder,
  });

  factory GachaPrizeModel.fromJson(Map<String, dynamic> j) => GachaPrizeModel(
        id: j['id'].toString(),
        label: j['label'] ?? '',
        emoji: j['emoji'] ?? '🎁',
        pointsValue: j['points_value'] ?? 0,
        isZonk: j['is_zonk'] ?? false,
        weight: j['weight'] ?? 1,
        colorHex: j['color_hex'] ?? '#3E2723',
        sortOrder: j['sort_order'] ?? 0,
      );
}

class GachaHistoryEntry {
  final String id;
  final String prizeLabel;
  final int pointsWon;
  final bool isZonk;
  final String? orderId;
  final DateTime createdAt;

  GachaHistoryEntry({
    required this.id,
    required this.prizeLabel,
    required this.pointsWon,
    required this.isZonk,
    this.orderId,
    required this.createdAt,
  });

  factory GachaHistoryEntry.fromJson(Map<String, dynamic> j) =>
      GachaHistoryEntry(
        id: j['id'].toString(),
        prizeLabel: j['prize_label'] ?? '',
        pointsWon: j['points_won'] ?? 0,
        isZonk: j['is_zonk'] ?? false,
        orderId: j['order_id'],
        createdAt: DateTime.parse(j['created_at']),
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
// REWARDS SERVICE — singleton, mengikuti pola AuthService
// ═══════════════════════════════════════════════════════════════════════════════
class RewardsService {
  RewardsService._();
  static final instance = RewardsService._();

  // ── Saldo poin bersama (Poin & Reward + Minigame) ──────────────────────────
  // Semua tampilan saldo mendengarkan notifier ini supaya sinkron tanpa reload.
  final balance = ValueNotifier<int?>(null);
  RealtimeChannel? _walletChannel;

  /// Dengarkan perubahan points_wallet milik user secara real time.
  /// Dipanggil ulang aman; kalau realtime belum aktif di proyek Supabase,
  /// saldo tetap disegarkan setelah tiap aksi & saat app kembali dibuka.
  void watchBalance() {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      stopWatchingBalance();
      return;
    }
    if (_walletChannel != null) return;
    _walletChannel = _sb
        .channel('points_wallet:${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'points_wallet',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            final b = payload.newRecord['balance'];
            if (b is num) balance.value = b.toInt();
          },
        )
        .subscribe();
  }

  void stopWatchingBalance() {
    final ch = _walletChannel;
    _walletChannel = null;
    if (ch != null) _sb.removeChannel(ch);
  }

  // ── Helper: hitung poin dari total belanja (priceValue dalam ribuan) ───────
  int calculatePoints(int totalPriceInThousands) =>
      totalPriceInThousands * kPointsPerThousand;

  // ── WALLET ───────────────────────────────────────────────────────────────
  Future<int> getPointsBalance() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return 0;
    try {
      final data = await _sb
          .from('points_wallet')
          .select('balance')
          .eq('user_id', user.id)
          .maybeSingle();
      final value = (data?['balance'] ?? 0) as int;
      balance.value = value;
      return value;
    } catch (e) {
      print('❌ getPointsBalance error: $e');
      return 0;
    }
  }

  Future<int> getGachaTicketBalance() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return 0;
    try {
      final data = await _sb
          .from('gacha_tickets')
          .select('balance')
          .eq('user_id', user.id)
          .maybeSingle();
      return data?['balance'] ?? 0;
    } catch (e) {
      print('❌ getGachaTicketBalance error: $e');
      return 0;
    }
  }

  // ── EARN POIN + TIKET GACHA SETELAH CHECKOUT ────────────────────────────
  // Dipanggil tepat setelah order berhasil disimpan ke Supabase.
  Future<bool> earnFromOrder({
    required String orderId,
    required int totalPriceInThousands,
    required String orderSummary,
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null) return false;

    final pointsEarned = calculatePoints(totalPriceInThousands);

    try {
      // 1) Pastikan wallet ada, lalu update saldo poin
      final currentWallet = await _sb
          .from('points_wallet')
          .select('balance, lifetime_earned')
          .eq('user_id', user.id)
          .maybeSingle();

      final newBalance = (currentWallet?['balance'] ?? 0) + pointsEarned;
      final newLifetime =
          (currentWallet?['lifetime_earned'] ?? 0) + pointsEarned;

      await _sb.from('points_wallet').upsert({
        'user_id': user.id,
        'balance': newBalance,
        'lifetime_earned': newLifetime,
        'updated_at': DateTime.now().toIso8601String(),
      });

      // 2) Catat log poin
      await _sb.from('points_history').insert({
        'user_id': user.id,
        'type': 'earn_order',
        'amount': pointsEarned,
        'balance_after': newBalance,
        'reference_id': orderId,
        'description': 'Belanja $orderSummary',
      });

      // 3) Tambah 1 tiket gacha
      final currentTickets = await _sb
          .from('gacha_tickets')
          .select('balance, lifetime_earned')
          .eq('user_id', user.id)
          .maybeSingle();

      final newTicketBalance =
          (currentTickets?['balance'] ?? 0) + kGachaTicketsPerOrder;
      final newTicketLifetime =
          (currentTickets?['lifetime_earned'] ?? 0) + kGachaTicketsPerOrder;

      await _sb.from('gacha_tickets').upsert({
        'user_id': user.id,
        'balance': newTicketBalance,
        'lifetime_earned': newTicketLifetime,
        'updated_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      print('❌ earnFromOrder error: $e');
      return false;
    }
  }

  // ── HISTORY POIN ─────────────────────────────────────────────────────────
  Future<List<PointsHistoryEntry>> getPointsHistory() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return [];
    try {
      final data = await _sb
          .from('points_history')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      return (data as List)
          .map((e) => PointsHistoryEntry.fromJson(e))
          .toList();
    } catch (e) {
      print('❌ getPointsHistory error: $e');
      return [];
    }
  }

  // ── VOUCHERS ─────────────────────────────────────────────────────────────
  Future<List<VoucherModel>> getAvailableVouchers() async {
    try {
      final data = await _sb
          .from('vouchers')
          .select()
          .eq('is_active', true)
          .order('points_cost', ascending: true);
      return (data as List).map((e) => VoucherModel.fromJson(e)).toList();
    } catch (e) {
      print('❌ getAvailableVouchers error: $e');
      return [];
    }
  }

  Future<List<UserVoucherModel>> getMyVouchers() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return [];
    try {
      final data = await _sb
          .from('user_vouchers')
          .select()
          .eq('user_id', user.id)
          .order('redeemed_at', ascending: false);
      return (data as List)
          .map((e) => UserVoucherModel.fromJson(e))
          .toList();
    } catch (e) {
      print('❌ getMyVouchers error: $e');
      return [];
    }
  }

  // ── TUKAR POIN → VOUCHER ────────────────────────────────────────────────
  Future<({bool success, String message})> redeemVoucher(
      VoucherModel voucher) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      return (success: false, message: 'Kamu belum login');
    }

    try {
      final wallet = await _sb
          .from('points_wallet')
          .select('balance')
          .eq('user_id', user.id)
          .maybeSingle();
      final currentBalance = wallet?['balance'] ?? 0;

      if (currentBalance < voucher.pointsCost) {
        return (success: false, message: 'Poin kamu tidak cukup');
      }

      final newBalance = currentBalance - voucher.pointsCost;
      final code = _generateVoucherCode();

      // 1) Kurangi saldo poin
      await _sb.from('points_wallet').update({
        'balance': newBalance,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', user.id);

      // 2) Catat log poin (keluar)
      await _sb.from('points_history').insert({
        'user_id': user.id,
        'type': 'redeem_voucher',
        'amount': -voucher.pointsCost,
        'balance_after': newBalance,
        'reference_id': voucher.id,
        'description': 'Tukar voucher ${voucher.title}',
      });

      // 3) Buat kepemilikan voucher baru
      await _sb.from('user_vouchers').insert({
        'user_id': user.id,
        'voucher_id': voucher.id,
        'title': voucher.title,
        'discount_percent': voucher.discountPercent,
        'min_purchase': voucher.minPurchase,
        'points_spent': voucher.pointsCost,
        'status': 'aktif',
        'code': code,
      });

      balance.value = newBalance;
      return (success: true, message: 'Voucher berhasil ditukar! Kode: $code');
    } catch (e) {
      print('❌ redeemVoucher error: $e');
      return (success: false, message: 'Gagal menukar voucher: $e');
    }
  }

  String _generateVoucherCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random();
    final suffix =
        List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
    return 'KR-$suffix';
  }

  // ── GACHA: AMBIL DAFTAR HADIAH (UNTUK GAMBAR RODA) ─────────────────────
  Future<List<GachaPrizeModel>> getGachaPrizes() async {
    try {
      final data = await _sb
          .from('gacha_prizes')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      return (data as List).map((e) => GachaPrizeModel.fromJson(e)).toList();
    } catch (e) {
      print('❌ getGachaPrizes error: $e');
      return [];
    }
  }

  // ── GACHA: PUTAR RODA (pakai 1 tiket) ───────────────────────────────────
  // Mengembalikan prize yang menang beserta index-nya di list `prizes`
  // (index dipakai UI untuk menentukan target rotasi roda).
  Future<({bool success, String message, GachaPrizeModel? prize, int index})>
      playGacha(List<GachaPrizeModel> prizes) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      return (
        success: false,
        message: 'Kamu belum login',
        prize: null,
        index: -1
      );
    }
    if (prizes.isEmpty) {
      return (
        success: false,
        message: 'Hadiah gacha belum tersedia',
        prize: null,
        index: -1
      );
    }

    try {
      final tickets = await _sb
          .from('gacha_tickets')
          .select('balance')
          .eq('user_id', user.id)
          .maybeSingle();
      final currentTickets = tickets?['balance'] ?? 0;

      if (currentTickets < 1) {
        return (
          success: false,
          message: 'Tiket gacha kamu habis. Belanja dulu yuk!',
          prize: null,
          index: -1
        );
      }

      // ── Random tertimbang (weighted random) berdasarkan kolom weight ──
      final totalWeight = prizes.fold<int>(0, (s, p) => s + p.weight);
      final roll = Random().nextInt(totalWeight);
      int cumulative = 0;
      GachaPrizeModel winner = prizes.last;
      int winnerIndex = prizes.length - 1;
      for (int i = 0; i < prizes.length; i++) {
        cumulative += prizes[i].weight;
        if (roll < cumulative) {
          winner = prizes[i];
          winnerIndex = i;
          break;
        }
      }

      // 1) Kurangi 1 tiket
      final newTicketBalance = currentTickets - 1;
      await _sb.from('gacha_tickets').update({
        'balance': newTicketBalance,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('user_id', user.id);

      // 2) Catat riwayat gacha
      await _sb.from('gacha_history').insert({
        'user_id': user.id,
        'prize_id': winner.id,
        'prize_label': winner.label,
        'points_won': winner.pointsValue,
        'is_zonk': winner.isZonk,
      });

      // 3) Jika menang poin, tambahkan ke wallet poin utama + log
      if (!winner.isZonk && winner.pointsValue > 0) {
        final wallet = await _sb
            .from('points_wallet')
            .select('balance, lifetime_earned')
            .eq('user_id', user.id)
            .maybeSingle();
        final newBalance = (wallet?['balance'] ?? 0) + winner.pointsValue;
        final newLifetime =
            (wallet?['lifetime_earned'] ?? 0) + winner.pointsValue;

        await _sb.from('points_wallet').upsert({
          'user_id': user.id,
          'balance': newBalance,
          'lifetime_earned': newLifetime,
          'updated_at': DateTime.now().toIso8601String(),
        });

        await _sb.from('points_history').insert({
          'user_id': user.id,
          'type': 'earn_gacha',
          'amount': winner.pointsValue,
          'balance_after': newBalance,
          'description': 'Menang ${winner.label} dari Kedai Gacha',
        });
      }

      return (
        success: true,
        message: winner.isZonk
            ? 'Yah, zonk! Coba lagi lain kali ya 😢'
            : 'Selamat! Kamu dapat ${winner.label} 🎉',
        prize: winner,
        index: winnerIndex,
      );
    } catch (e) {
      print('❌ playGacha error: $e');
      return (
        success: false,
        message: 'Gagal memutar gacha: $e',
        prize: null,
        index: -1
      );
    }
  }

  // ── GACHA: HISTORY ──────────────────────────────────────────────────────
  Future<List<GachaHistoryEntry>> getGachaHistory() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return [];
    try {
      final data = await _sb
          .from('gacha_history')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      return (data as List)
          .map((e) => GachaHistoryEntry.fromJson(e))
          .toList();
    } catch (e) {
      print('❌ getGachaHistory error: $e');
      return [];
    }
  }
}
