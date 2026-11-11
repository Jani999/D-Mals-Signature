import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'rewards_service.dart';

class PointsPage extends StatefulWidget {
  const PointsPage({super.key});

  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends State<PointsPage>
    with SingleTickerProviderStateMixin {
  final _rs = RewardsService.instance;
  late TabController _tabCtrl;

  bool _loading = true;
  int _balance = 0;
  List<PointsHistoryEntry> _history = [];
  List<VoucherModel> _vouchers = [];
  List<UserVoucherModel> _myVouchers = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _rs.balance.addListener(_onBalance);
    _load();
  }

  // Saldo ikut berubah saat poin dipakai/didapat di Minigame (tanpa reload).
  void _onBalance() {
    final b = _rs.balance.value;
    if (b != null && b != _balance && mounted) setState(() => _balance = b);
  }

  @override
  void dispose() {
    _rs.balance.removeListener(_onBalance);
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _rs.getPointsBalance(),
      _rs.getPointsHistory(),
      _rs.getAvailableVouchers(),
      _rs.getMyVouchers(),
    ]);
    if (!mounted) return;
    setState(() {
      _balance = results[0] as int;
      _history = results[1] as List<PointsHistoryEntry>;
      _vouchers = results[2] as List<VoucherModel>;
      _myVouchers = results[3] as List<UserVoucherModel>;
      _loading = false;
    });
  }

  Future<void> _redeem(VoucherModel v, AdaptiveColors c) async {
    if (_balance < v.pointsCost) {
      _showSnack('Poin kamu tidak cukup untuk voucher ini', c, isError: true);
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Tukar Voucher?',
            style: TextStyle(color: c.primary, fontWeight: FontWeight.w700)),
        content: Text(
          '${v.title} seharga ${v.pointsCost} poin akan ditukar. Lanjutkan?',
          style: TextStyle(color: c.textPrimary, fontSize: 13),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Batal', style: TextStyle(color: c.textMuted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Tukar',
                  style: TextStyle(
                      color: c.primary, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (confirm != true) return;

    final result = await _rs.redeemVoucher(v);
    if (!mounted) return;
    _showSnack(result.message, c, isError: !result.success);
    if (result.success) _load();
  }

  void _showSnack(String msg, AdaptiveColors c, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? c.errorRed : c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text(msg, style: TextStyle(color: Colors.white, fontSize: 13)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(children: [
          _buildHeader(c),
          _buildBalanceCard(c),
          const SizedBox(height: 8),
          _buildTabBar(c),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: c.primary))
                : TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildHistoryTab(c),
                      _buildVoucherCatalogTab(c),
                      _buildMyVouchersTab(c),
                    ],
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                size: 16, color: c.primary),
          ),
        ),
        const SizedBox(width: 16),
        Text('Poin & Reward',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: c.primary,
                letterSpacing: -0.5)),
        const Spacer(),
        GestureDetector(
          onTap: _load,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Icon(Icons.refresh_rounded, size: 18, color: c.primary),
          ),
        ),
      ]),
    );
  }

  Widget _buildBalanceCard(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [c.primary, c.primary.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: c.primary.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('🪙', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text('Saldo Poin Kamu',
                style: TextStyle(
                    fontSize: 12,
                    color: c.cardBg.withOpacity(0.85),
                    fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Text(
            _loading ? '...' : '$_balance',
            style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: c.cardBg,
                letterSpacing: -0.5),
          ),
          const SizedBox(height: 4),
          Text('≈ Rp ${(_balance / 100).toStringAsFixed(0)}k nilai belanja',
              style:
                  TextStyle(fontSize: 11, color: c.cardBg.withOpacity(0.75))),
        ]),
      ),
    );
  }

  Widget _buildTabBar(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.border),
        ),
        child: TabBar(
          controller: _tabCtrl,
          indicator: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.all(4),
          dividerColor: Colors.transparent,
          labelColor: c.cardBg,
          unselectedLabelColor: c.textMuted,
          labelStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'Riwayat'),
            Tab(text: 'Tukar Voucher'),
            Tab(text: 'Voucherku'),
          ],
        ),
      ),
    );
  }

  // ── TAB 1: RIWAYAT POIN ───────────────────────────────────────────────────
  Widget _buildHistoryTab(AdaptiveColors c) {
    if (_history.isEmpty) {
      return _emptyState('📜', 'Belum ada riwayat poin',
          'Yuk belanja roti untuk mulai kumpulkan poin!', c);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: _history.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) => _historyCard(_history[i], c),
    );
  }

  Widget _historyCard(PointsHistoryEntry e, AdaptiveColors c) {
    final isPositive = e.amount >= 0;
    final icon = switch (e.type) {
      'earn_order' => Icons.shopping_bag_outlined,
      'earn_gacha' => Icons.casino_outlined,
      'redeem_voucher' => Icons.confirmation_number_outlined,
      _ => Icons.swap_horiz_rounded,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: (isPositive ? c.successGreen : c.errorRed).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon,
              size: 18, color: isPositive ? c.successGreen : c.errorRed),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.description ?? _typeLabel(e.type),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(_formatDateTime(e.createdAt),
                style: TextStyle(fontSize: 11, color: c.textMuted)),
          ]),
        ),
        Text(
          '${isPositive ? '+' : ''}${e.amount}',
          style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isPositive ? c.successGreen : c.errorRed),
        ),
      ]),
    );
  }

  String _typeLabel(String type) => switch (type) {
        'earn_order' => 'Poin dari pembelian',
        'earn_gacha' => 'Poin dari gacha',
        'pet_claim' => 'Hasil merawat pet',
        'gacha_1x' => 'Gacha pet 1x',
        'gacha_10x' => 'Gacha pet 10x',
        'redeem_voucher' => 'Tukar voucher',
        _ => 'Penyesuaian poin',
      };

  // ── TAB 2: KATALOG VOUCHER ────────────────────────────────────────────────
  Widget _buildVoucherCatalogTab(AdaptiveColors c) {
    if (_vouchers.isEmpty) {
      return _emptyState(
          '🎫', 'Belum ada voucher', 'Voucher akan segera hadir!', c);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: _vouchers.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) => _voucherCatalogCard(_vouchers[i], c),
    );
  }

  Widget _voucherCatalogCard(VoucherModel v, AdaptiveColors c) {
    final affordable = _balance >= v.pointsCost;
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: c.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text('${v.discountPercent}%',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.primary)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v.title,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary)),
              const SizedBox(height: 2),
              if (v.description != null && v.description!.isNotEmpty)
                Text(v.description!,
                    style: TextStyle(fontSize: 11, color: c.textMuted)),
              const SizedBox(height: 6),
              Row(children: [
                const Text('🪙', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 4),
                Text('${v.pointsCost} poin',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.primary)),
              ]),
            ]),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: affordable ? () => _redeem(v, c) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: affordable ? c.primary : c.border,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Tukar',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: affordable ? c.cardBg : c.textMuted)),
            ),
          ),
        ]),
      ),
    );
  }

  // ── TAB 3: VOUCHER MILIKKU ───────────────────────────────────────────────
  Widget _buildMyVouchersTab(AdaptiveColors c) {
    if (_myVouchers.isEmpty) {
      return _emptyState('🎟️', 'Belum punya voucher',
          'Tukar poin kamu di tab "Tukar Voucher"', c);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: _myVouchers.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) => _myVoucherCard(_myVouchers[i], c),
    );
  }

  Widget _myVoucherCard(UserVoucherModel v, AdaptiveColors c) {
    final usable = v.isUsable;
    Color statusColor;
    String statusLabel;
    if (v.status == 'terpakai') {
      statusColor = c.textMuted;
      statusLabel = 'Terpakai';
    } else if (v.isExpired) {
      statusColor = c.errorRed;
      statusLabel = 'Kedaluwarsa';
    } else {
      statusColor = c.successGreen;
      statusLabel = 'Aktif';
    }

    return Opacity(
      opacity: usable ? 1.0 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: c.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.local_offer_rounded, color: c.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child:
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(v.title,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text('Kode: ${v.code}',
                      style: TextStyle(fontSize: 11, color: c.textMuted)),
                ]),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(statusLabel,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: statusColor)),
              ),
            ]),
            const SizedBox(height: 10),
            Divider(color: c.border, height: 1),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    v.minPurchase > 0
                        ? 'Min. belanja Rp ${v.minPurchase}k'
                        : 'Tanpa minimum belanja',
                    style: TextStyle(fontSize: 11, color: c.textMuted)),
                Text('Berlaku s/d ${_formatDate(v.expiresAt)}',
                    style: TextStyle(fontSize: 11, color: c.textMuted)),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Widget _emptyState(
      String emoji, String title, String subtitle, AdaptiveColors c) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 80,
          height: 80,
          decoration:
              BoxDecoration(color: c.accent.withOpacity(0.3), shape: BoxShape.circle),
          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 36))),
        ),
        const SizedBox(height: 16),
        Text(title,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: c.primary)),
        const SizedBox(height: 4),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: c.textMuted)),
      ]),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${_formatDate(dt)}, $h:$m WIB';
  }
}
