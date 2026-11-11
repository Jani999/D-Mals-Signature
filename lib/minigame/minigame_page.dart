import 'dart:async';

import 'package:flutter/material.dart';

import '../gacha.dart';
import '../rewards_service.dart';
import '../theme_manager.dart';
import 'minigame_logic.dart';
import 'minigame_models.dart';
import 'minigame_repository.dart';
import 'minigame_sheets.dart';
import 'minigame_widgets.dart';

String formatPoints(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

// Posisi kaki pet di permukaan pulau (relatif lebar/tinggi pulau):
// 3 di barisan belakang, 2 di depan (selang-seling agar tidak menumpuk).
const _slotPositions = [
  Offset(.20, .42),
  Offset(.50, .38),
  Offset(.80, .42),
  Offset(.35, .70),
  Offset(.65, .70),
];
const _pillHeight = 36.0;

// ═══════════════════════════════════════════════════════════════════════════════
// HALAMAN MINIGAME (gabungan Pojok Gacha + Pojok Game)
// ═══════════════════════════════════════════════════════════════════════════════
class MinigamePage extends StatefulWidget {
  const MinigamePage({super.key});

  @override
  State<MinigamePage> createState() => _MinigamePageState();
}

class _MinigamePageState extends State<MinigamePage>
    with WidgetsBindingObserver {
  final _repo = MinigameRepository.instance;
  MinigameState? _state;
  String? _error;
  bool _claimingAll = false;
  final Set<String> _claiming = {};
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _state != null) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _error = null);
    try {
      final st = await _repo.loadState();
      if (mounted) setState(() => _state = st);
    } on MinigameException catch (e) {
      if (mounted && !silent) setState(() => _error = e.message);
    }
  }

  List<OwnedPet> _ready(MinigameState st) =>
      st.active.where((p) => MinigameLogic.isReady(p, st.now)).toList();

  Future<void> _claim({String? petId}) async {
    if (_claimingAll || (petId != null && _claiming.contains(petId))) return;
    setState(() => petId == null ? _claimingAll = true : _claiming.add(petId));
    try {
      final r = await _repo.claimPoints(userPetId: petId);
      if (!mounted) return;
      showBrandSnack(
          context,
          r.total > 0
              ? '🪙 +${formatPoints(r.total)} poin masuk ke saldomu'
              : 'Belum ada pet yang siap diklaim');
      await _load(silent: true);
    } on MinigameException catch (e) {
      if (mounted) showBrandSnack(context, e.message, isError: true);
    } finally {
      if (mounted) {
        setState(() =>
            petId == null ? _claimingAll = false : _claiming.remove(petId));
      }
    }
  }

  Future<void> _openKelola() async {
    await showKelolaSheet(context, _repo);
    await _load(silent: true);
  }

  Future<void> _openKatalog() async {
    final st = _state;
    if (st == null) return;
    await showKatalogSheet(context, st);
  }

  Future<void> _openGacha() async {
    await showGachaDialog(context, _repo);
    await _load(silent: true);
  }

  void _openTicketWheel() {
    Navigator.push(
            context, MaterialPageRoute(builder: (_) => const GachaPage()))
        .then((_) => _load(silent: true));
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final st = _state;
    return Scaffold(
      backgroundColor: c.skyGradient.last,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: c.skyGradient,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(children: [
          const Positioned.fill(child: _Clouds()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(children: [
                  _buildTopBar(c, st),
                  Expanded(
                    child: st == null
                        ? _buildLoadingOrError(c)
                        : _Island(
                            state: st,
                            claiming: _claiming,
                            onClaim: (id) => _claim(petId: id),
                            onEmptySlot: _openKelola,
                          ),
                  ),
                  _buildDock(c, st),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildLoadingOrError(AdaptiveColors c) {
    if (_error == null) {
      return Center(child: CircularProgressIndicator(color: c.primary));
    }
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: c.cardBg, borderRadius: BorderRadius.circular(20)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_off_rounded, color: c.textMuted, size: 36),
          const SizedBox(height: 10),
          Text(_error!,
              textAlign: TextAlign.center,
              style:
                  TextStyle(fontSize: 13, color: c.textPrimary, height: 1.5)),
          const SizedBox(height: 14),
          BrandButton(
              label: 'Coba Lagi', icon: Icons.refresh_rounded, onTap: _load),
        ]),
      ),
    );
  }

  Widget _buildTopBar(AdaptiveColors c, MinigameState? st) {
    final readyCount = st == null ? 0 : _ready(st).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(children: [
        Row(children: [
          BrandIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: 'Kembali',
              onTap: () => Navigator.pop(context)),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Minigame',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                    letterSpacing: -0.5)),
          ),
          ValueListenableBuilder<int?>(
            valueListenable: RewardsService.instance.balance,
            builder: (_, bal, __) => Semantics(
              label: 'Saldo poin ${bal ?? st?.balance ?? 0}',
              excludeSemantics: true,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                        color: c.primary.withOpacity(.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('🪙', style: TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Text(formatPoints(bal ?? st?.balance ?? 0),
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: c.cardBg)),
                ]),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
              child: _pill(
            c,
            icon: Icons.confirmation_number_outlined,
            label: 'Roda Tiket',
            onTap: _openTicketWheel,
          )),
          const SizedBox(width: 8),
          Flexible(
              child: _pill(
            c,
            icon: Icons.savings_outlined,
            label: 'Klaim Semua',
            highlight: readyCount > 0,
            loading: _claimingAll,
            onTap: readyCount > 0 ? () => _claim() : null,
            badge: '$readyCount',
          )),
        ]),
      ]),
    );
  }

  Widget _pill(AdaptiveColors c,
      {required IconData icon,
      required String label,
      VoidCallback? onTap,
      bool highlight = false,
      bool loading = false,
      String? badge}) {
    final fg = onTap == null ? c.textMuted : c.primary;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: badge == null ? label : '$label, $badge siap',
      excludeSemantics: true,
      child: Material(
        color: c.cardBg.withOpacity(.92),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: highlight ? c.tierLegendB : c.border,
                  width: highlight ? 2 : 1),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (loading)
                SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg))
              else
                Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: fg)),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: highlight ? c.errorRed : c.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(badge,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: highlight ? Colors.white : c.textMuted)),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildDock(AdaptiveColors c, MinigameState? st) {
    final enabled = st != null;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: c.navBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
        boxShadow: [
          BoxShadow(
              color: c.primary.withOpacity(.12),
              blurRadius: 18,
              offset: const Offset(0, 6))
        ],
      ),
      child: Row(children: [
        Expanded(
          child: _dockButton(c,
              label: 'Gacha',
              leading: Icon(Icons.redeem_rounded, size: 22, color: c.cardBg),
              filled: true,
              onTap: enabled ? _openGacha : null),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _dockButton(c,
              label: 'Kelola',
              leading: Icon(Icons.pets_rounded, size: 20, color: c.primary),
              trailing: st == null ? null : '${st.active.length}/${st.slots}',
              onTap: enabled ? _openKelola : null),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _dockButton(c,
              label: 'Katalog',
              leading:
                  Icon(Icons.menu_book_rounded, size: 20, color: c.primary),
              onTap: enabled ? _openKatalog : null),
        ),
      ]),
    );
  }

  Widget _dockButton(AdaptiveColors c,
      {required String label,
      required Widget leading,
      String? trailing,
      bool filled = false,
      VoidCallback? onTap}) {
    final fg = filled ? c.cardBg : c.primary;
    return Semantics(
      container: true,
      button: true,
      label: trailing == null ? label : '$label, $trailing slot terisi',
      excludeSemantics: true,
      child: Material(
        color: filled ? c.primary : c.accent.withOpacity(.35),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 62,
            child: Stack(clipBehavior: Clip.none, children: [
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  leading,
                  const SizedBox(height: 3),
                  Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: fg)),
                ]),
              ),
              if (trailing != null)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: c.cardBg,
                        borderRadius: BorderRadius.circular(8)),
                    child: Text(trailing,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: c.primary)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// PULAU MELAYANG + PET
// ═══════════════════════════════════════════════════════════════════════════════
class _Island extends StatelessWidget {
  final MinigameState state;
  final Set<String> claiming;
  final ValueChanged<String> onClaim;
  final VoidCallback onEmptySlot;
  const _Island(
      {required this.state,
      required this.claiming,
      required this.onClaim,
      required this.onEmptySlot});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 16).clamp(0.0, 520.0);
      final h = w * 1.05;
      final scale = (box.maxHeight / (h + 60)).clamp(0.0, 1.0);
      final iw = w * scale, ih = h * scale;
      final petSize = (iw * .16).clamp(52.0, 84.0);
      final bySlot = {for (final p in state.active) p.slotIndex: p};
      return Center(
        child: SizedBox(
          width: iw,
          height: ih,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child:
                  CustomPaint(painter: _IslandPainter(AdaptiveColors(context))),
            ),
            for (var i = 0; i < state.slots && i < _slotPositions.length; i++)
              Positioned(
                left: _slotPositions[i].dx * iw - petSize,
                top: _slotPositions[i].dy * ih - petSize - _pillHeight - 2,
                width: petSize * 2,
                child: bySlot[i] == null
                    ? _EmptySlot(size: petSize, onTap: onEmptySlot)
                    : _PetOnIsland(
                        pet: bySlot[i]!,
                        now: state.now,
                        size: petSize,
                        claiming: claiming.contains(bySlot[i]!.id),
                        onClaim: () => onClaim(bySlot[i]!.id),
                      ),
              ),
          ]),
        ),
      );
    });
  }
}

class _PetOnIsland extends StatelessWidget {
  final OwnedPet pet;
  final DateTime now;
  final double size;
  final bool claiming;
  final VoidCallback onClaim;
  const _PetOnIsland(
      {required this.pet,
      required this.now,
      required this.size,
      required this.claiming,
      required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final ready = MinigameLogic.isReady(pet, now);
    final remaining = MinigameLogic.remaining(pet, now);
    final tier = pet.species.tier;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (ready)
        Semantics(
          container: true,
          button: true,
          label: 'Klaim poin ${pet.species.name}',
          excludeSemantics: true,
          child: Material(
            color: c.primary,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: claiming ? null : onClaim,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: _pillHeight,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: claiming
                    ? Center(
                        widthFactor: 2,
                        child: SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: c.cardBg)),
                      )
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('🪙 Klaim',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: c.cardBg)),
                      ]),
              ),
            ),
          ),
        )
      else
        Semantics(
          label:
              'Siap diklaim dalam ${MinigameLogic.formatRemaining(remaining)}',
          excludeSemantics: true,
          child: Container(
            height: _pillHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: c.cardBg,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: c.primary.withOpacity(.12), blurRadius: 8)
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.schedule_rounded, size: 12, color: c.textMuted),
              const SizedBox(width: 4),
              Text(MinigameLogic.formatRemaining(remaining),
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ]),
          ),
        ),
      const SizedBox(height: 2),
      Stack(alignment: Alignment.center, children: [
        if (tier != PetTier.common)
          Container(
            width: size * .9,
            height: size * .9,
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
              BoxShadow(
                  color: tierColor(c, tier).withOpacity(.45),
                  blurRadius: size * .35)
            ]),
          ),
        PetImage(pet.species, size: size),
      ]),
      Container(
        padding: const EdgeInsets.fromLTRB(3, 2, 8, 2),
        decoration: BoxDecoration(
            color: c.cardBg.withOpacity(.95),
            borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 16,
            height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                shape: BoxShape.circle, gradient: tierGradient(c, tier)),
            child: Text(tier.label[0],
                style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(pet.species.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary)),
          ),
        ]),
      ),
    ]);
  }
}

class _EmptySlot extends StatelessWidget {
  final double size;
  final VoidCallback onTap;
  const _EmptySlot({required this.size, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Padding(
      padding: const EdgeInsets.only(top: _pillHeight + 6),
      child: Center(
        child: Semantics(
          container: true,
          button: true,
          label: 'Slot kosong, pasang pet',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: size * .75,
              height: size * .75,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(.25),
                border:
                    Border.all(color: Colors.white.withOpacity(.8), width: 2),
              ),
              child: Icon(Icons.add_rounded, color: c.islandSoilDark),
            ),
          ),
        ),
      ),
    );
  }
}

class _IslandPainter extends CustomPainter {
  final AdaptiveColors c;
  _IslandPainter(this.c);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final top = Rect.fromLTWH(w * .03, h * .12, w * .94, h * .62);

    // Tebing bawah (tanah) bergerigi
    final cliff = Path()
      ..moveTo(w * .04, h * .46)
      ..lineTo(w * .14, h * .7)
      ..lineTo(w * .24, h * .74)
      ..lineTo(w * .3, h * .88)
      ..lineTo(w * .4, h * .84)
      ..lineTo(w * .5, h * .99)
      ..lineTo(w * .6, h * .85)
      ..lineTo(w * .7, h * .9)
      ..lineTo(w * .78, h * .74)
      ..lineTo(w * .88, h * .7)
      ..lineTo(w * .96, h * .46)
      ..close();
    canvas.drawPath(cliff, Paint()..color = c.islandSoilDark);
    canvas.drawPath(
        Path()
          ..moveTo(w * .1, h * .5)
          ..lineTo(w * .24, h * .68)
          ..lineTo(w * .4, h * .74)
          ..lineTo(w * .5, h * .86)
          ..lineTo(w * .62, h * .74)
          ..lineTo(w * .78, h * .68)
          ..lineTo(w * .9, h * .5)
          ..close(),
        Paint()..color = c.islandSoil);

    // Tepi rumput + permukaan
    canvas.drawOval(
        top.shift(Offset(0, h * .035)), Paint()..color = c.islandGrassEdge);
    canvas.drawOval(top, Paint()..color = c.islandGrass);

    // Detail: sorotan & semak kecil
    canvas.drawOval(Rect.fromLTWH(w * .2, h * .18, w * .45, h * .12),
        Paint()..color = Colors.white.withOpacity(.12));
    final bush = Paint()..color = c.islandGrassEdge;
    for (final o in const [Offset(.1, .42), Offset(.9, .4), Offset(.62, .7)]) {
      canvas.drawCircle(Offset(w * o.dx, h * o.dy), w * .025, bush);
      canvas.drawCircle(Offset(w * o.dx + w * .03, h * o.dy), w * .02, bush);
    }
  }

  @override
  bool shouldRepaint(covariant _IslandPainter o) => o.c.isDark != c.isDark;
}

class _Clouds extends StatelessWidget {
  const _Clouds();

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    Widget cloud(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
            color: c.cloud, borderRadius: BorderRadius.circular(h)));
    return IgnorePointer(
      child: Stack(children: [
        Positioned(top: 30, left: -40, child: cloud(180, 60)),
        Positioned(top: 170, right: -30, child: cloud(150, 50)),
        Positioned(bottom: 170, left: -20, child: cloud(130, 44)),
        Positioned(bottom: 240, right: 30, child: cloud(90, 30)),
      ]),
    );
  }
}
