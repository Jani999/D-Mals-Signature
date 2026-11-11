import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme_manager.dart';
import 'minigame_models.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// TOKEN TIER
// ═══════════════════════════════════════════════════════════════════════════════
Color tierColor(AdaptiveColors c, PetTier t) => switch (t) {
      PetTier.common => c.tierCommon,
      PetTier.rare => c.tierRare,
      PetTier.legend => c.tierLegendB,
    };

Gradient tierGradient(AdaptiveColors c, PetTier t) => t == PetTier.legend
    ? LinearGradient(
        colors: c.tierLegendGradient,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight)
    : LinearGradient(colors: [tierColor(c, t), tierColor(c, t)]);

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

// ═══════════════════════════════════════════════════════════════════════════════
// KOMPONEN KECIL
// ═══════════════════════════════════════════════════════════════════════════════
class TierBadge extends StatelessWidget {
  final PetTier tier;
  final bool compact;
  const TierBadge(this.tier, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9, vertical: compact ? 2 : 3),
      decoration: BoxDecoration(
        gradient: tierGradient(c, tier),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(tier.label,
          style: TextStyle(
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w800,
              letterSpacing: .3,
              color: tier == PetTier.legend
                  ? const Color(0xFF3B2418)
                  : Colors.white)),
    );
  }
}

class PetImage extends StatelessWidget {
  final PetSpecies species;
  final double size;
  final bool owned;
  const PetImage(this.species, {super.key, this.size = 72, this.owned = true});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return SvgPicture.asset(
      species.image,
      width: size,
      height: size,
      semanticsLabel: owned ? species.name : 'Pet belum dimiliki',
      colorFilter: owned
          ? null
          : ColorFilter.mode(c.textMuted.withOpacity(.55), BlendMode.srcIn),
      placeholderBuilder: (_) => SizedBox(width: size, height: size),
    );
  }
}

/// Tombol ikon kotak 44px — gaya sama dengan tombol header di halaman lain.
class BrandIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Widget? badge;
  const BrandIconButton(
      {super.key,
      required this.icon,
      required this.tooltip,
      this.onTap,
      this.badge});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        container: true,
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Icon(icon, size: 18, color: c.primary),
            ),
            if (badge != null) Positioned(top: -6, right: -6, child: badge!),
          ]),
        ),
      ),
    );
  }
}

class CountBadge extends StatelessWidget {
  final String text;
  const CountBadge(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.errorRed,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.cardBg, width: 2),
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 10, fontWeight: FontWeight.w800, color: Colors.white)),
    );
  }
}

/// Tombol utama brand (pill cokelat) dengan state loading & nonaktif.
class BrandButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool loading;
  final bool outlined;
  final bool expand;
  const BrandButton(
      {super.key,
      required this.label,
      this.icon,
      this.onTap,
      this.loading = false,
      this.outlined = false,
      this.expand = false});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final disabled = onTap == null || loading;
    final bg = outlined ? c.cardBg : (disabled ? c.border : c.primary);
    final fg = outlined ? c.primary : (disabled ? c.textMuted : c.cardBg);
    return Semantics(
      container: true,
      button: true,
      enabled: !disabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: outlined
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.border, width: 1.5))
                : null,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                      width: 16,
                      height: 16,
                      child:
                          CircularProgressIndicator(strokeWidth: 2, color: fg))
                else if (icon != null)
                  Icon(icon, size: 18, color: fg),
                if (loading || icon != null) const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: fg)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showBrandSnack(BuildContext context, String msg, {bool isError = false}) {
  final c = AdaptiveColors(context);
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? c.errorRed : c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text(msg, style: TextStyle(color: c.cardBg, fontSize: 13)),
    ));
}

// ═══════════════════════════════════════════════════════════════════════════════
// KOTAK HARTA — glow, kilau, sparkle sesuai tier
// tier null = kotak netral (warna brand), dipakai untuk gacha.
// ═══════════════════════════════════════════════════════════════════════════════
class TreasureBox extends StatefulWidget {
  final PetTier? tier;
  final double size;

  /// 0 = tertutup, 1 = tutup terbuka penuh.
  final double open;
  final bool shaking;
  const TreasureBox(
      {super.key,
      this.tier,
      this.size = 64,
      this.open = 0,
      this.shaking = false});

  @override
  State<TreasureBox> createState() => _TreasureBoxState();
}

class _TreasureBoxState extends State<TreasureBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = !reduceMotion(context);
    if (animate && !_started) {
      _loop.repeat();
      _started = true;
    } else if (!animate && _started) {
      _loop.stop();
      _started = false;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final tier = widget.tier;
    final still = reduceMotion(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          final t = still ? 0.25 : _loop.value;
          final pulse = 0.5 + 0.5 * sin(t * 2 * pi);
          final glowStrength = switch (tier) {
            PetTier.legend => 0.45 + 0.35 * pulse,
            PetTier.rare => 0.45,
            PetTier.common => 0.28,
            null => 0.0,
          };
          final glowColor = tier == null ? c.accent : tierColor(c, tier);
          final shake =
              widget.shaking && !still ? sin(t * 2 * pi * 12) * 0.06 : 0.0;
          return SizedBox(
            width: widget.size * 1.5,
            height: widget.size * 1.4,
            child: Stack(alignment: Alignment.center, children: [
              if (glowStrength > 0)
                Container(
                  width: widget.size * 1.15,
                  height: widget.size * 1.15,
                  decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                    BoxShadow(
                        color: glowColor.withOpacity(glowStrength),
                        blurRadius:
                            widget.size * (tier == PetTier.legend ? .5 : .35),
                        spreadRadius: widget.size * .05),
                  ]),
                ),
              Transform.rotate(
                angle: shake,
                child: CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _ChestPainter(
                    colors: tier == null
                        ? [c.primary, c.primary]
                        : (tier == PetTier.legend
                            ? c.tierLegendGradient
                            : [tierColor(c, tier), tierColor(c, tier)]),
                    trim: c.tierLegendA,
                    open: widget.open,
                    shine: tier == PetTier.rare || tier == PetTier.legend
                        ? (still ? -1 : t)
                        : -1,
                  ),
                ),
              ),
              if (tier == PetTier.legend)
                Positioned.fill(
                  child: CustomPaint(
                      painter: _SparklePainter(
                          t: still ? 0.3 : t, color: c.tierLegendA)),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _ChestPainter extends CustomPainter {
  final List<Color> colors;
  final Color trim;
  final double open;
  final double shine; // <0 = tanpa kilau, 0..1 = posisi sapuan kilau
  _ChestPainter(
      {required this.colors,
      required this.trim,
      required this.open,
      required this.shine});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = RRect.fromLTRBR(
        w * .08, h * .42, w * .92, h * .95, Radius.circular(w * .1));
    final fill = Paint()
      ..shader = LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)
          .createShader(Offset.zero & s);
    final dark = Paint()..color = Colors.black.withOpacity(.18);
    final trimPaint = Paint()..color = trim;

    // Badan
    canvas.drawRRect(body, fill);
    canvas.drawRect(Rect.fromLTWH(w * .08, h * .42, w * .84, h * .07), dark);
    canvas.drawRect(Rect.fromLTWH(w * .2, h * .42, w * .08, h * .53), dark);
    canvas.drawRect(Rect.fromLTWH(w * .72, h * .42, w * .08, h * .53), dark);

    // Tutup (berputar ke atas saat terbuka)
    canvas.save();
    canvas.translate(w * .08, h * .44);
    canvas.rotate(-open * 1.1);
    final lid = Path()
      ..moveTo(0, 0)
      ..lineTo(0, -h * .1)
      ..quadraticBezierTo(w * .42, -h * .42, w * .84, -h * .1)
      ..lineTo(w * .84, 0)
      ..close();
    canvas.drawPath(lid, fill);
    canvas.drawPath(lid, dark..color = Colors.black.withOpacity(.08));
    canvas.drawRect(Rect.fromLTWH(w * .12, -h * .3, w * .08, h * .3),
        dark..color = Colors.black.withOpacity(.18));
    canvas.drawRect(Rect.fromLTWH(w * .64, -h * .3, w * .08, h * .3), dark);
    canvas.restore();

    // Cahaya dari dalam saat terbuka
    if (open > 0) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(w * .5, h * .42), width: w * .8, height: h * .16),
          Paint()
            ..color = trim.withOpacity(.9 * open)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }

    // Gembok
    if (open < .3) {
      final lock = RRect.fromLTRBR(
          w * .42, h * .44, w * .58, h * .64, Radius.circular(w * .03));
      canvas.drawRRect(lock, trimPaint);
      canvas.drawCircle(Offset(w * .5, h * .53), w * .025, dark);
    }

    // Kilau berkala (Rare & Legend)
    if (shine >= 0 && shine < .5) {
      final x = -w * .3 + (shine / .5) * w * 1.6;
      canvas.save();
      canvas.clipRRect(body);
      canvas.drawPath(
          Path()
            ..moveTo(x, h * .4)
            ..lineTo(x + w * .14, h * .4)
            ..lineTo(x - w * .1, h)
            ..lineTo(x - w * .24, h)
            ..close(),
          Paint()..color = Colors.white.withOpacity(.35));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ChestPainter o) =>
      o.open != open || o.shine != shine || o.colors != colors;
}

class _SparklePainter extends CustomPainter {
  final double t;
  final Color color;
  _SparklePainter({required this.t, required this.color});

  static const _spots = [
    [.12, .18, 0.0],
    [.85, .12, .3],
    [.92, .6, .55],
    [.06, .7, .75],
    [.5, .04, .15],
    [.7, .9, .45],
  ];

  @override
  void paint(Canvas canvas, Size s) {
    for (final sp in _spots) {
      final phase = (t + sp[2]) % 1.0;
      final a = sin(phase * pi);
      if (a <= 0.05) continue;
      final r = s.width * .07 * a;
      final o = Offset(s.width * sp[0], s.height * sp[1]);
      final p = Path()
        ..moveTo(o.dx, o.dy - r)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
        ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r);
      canvas.drawPath(p, Paint()..color = Colors.white.withOpacity(a));
      canvas.drawCircle(o, r * .35, Paint()..color = color.withOpacity(a));
    }
  }

  @override
  bool shouldRepaint(covariant _SparklePainter o) => o.t != t;
}

// ═══════════════════════════════════════════════════════════════════════════════
// DIALOG BUKA KOTAK → REVEAL PET (dipakai notifikasi & gacha)
// ═══════════════════════════════════════════════════════════════════════════════
Future<List<PetGrant>?> showOpenBoxDialog(
  BuildContext context, {
  required PetTier? boxTier,
  required Future<List<PetGrant>> Function() action,
}) {
  return showDialog<List<PetGrant>>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _OpenBoxDialog(boxTier: boxTier, action: action),
  );
}

class _OpenBoxDialog extends StatefulWidget {
  final PetTier? boxTier;
  final Future<List<PetGrant>> Function() action;
  const _OpenBoxDialog({required this.boxTier, required this.action});

  @override
  State<_OpenBoxDialog> createState() => _OpenBoxDialogState();
}

class _OpenBoxDialogState extends State<_OpenBoxDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));
  List<PetGrant>? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final minShake = Future<void>.delayed(const Duration(milliseconds: 1100));
    try {
      final r = await widget.action();
      await minShake;
      if (!mounted) return;
      setState(() => _result = r);
      if (reduceMotion(context)) {
        _open.value = 1;
      } else {
        await _open.forward();
      }
      // Ganti ke tampilan reveal setelah tutup terbuka penuh.
      if (mounted) setState(() {});
    } on MinigameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  PetTier? get _bestTier => _result == null || _result!.isEmpty
      ? widget.boxTier
      : _result!
          .map((g) => g.species.tier)
          .reduce((a, b) => a.index >= b.index ? a : b);

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final result = _result;
    final revealed = result != null && _open.value >= 1;
    return Dialog(
      backgroundColor: c.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
          child: AnimatedBuilder(
            animation: _open,
            builder: (context, _) =>
                Column(mainAxisSize: MainAxisSize.min, children: [
              if (_error != null) ...[
                Icon(Icons.error_outline_rounded, color: c.errorRed, size: 40),
                const SizedBox(height: 12),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14, color: c.textPrimary, height: 1.5)),
                const SizedBox(height: 20),
                BrandButton(
                    label: 'Tutup',
                    expand: true,
                    onTap: () => Navigator.pop(context)),
              ] else if (!revealed) ...[
                TreasureBox(
                  tier: result == null ? widget.boxTier : _bestTier,
                  size: 110,
                  open: _open.value,
                  shaking: result == null,
                ),
                const SizedBox(height: 14),
                Text(result == null ? 'Membuka kotak...' : 'Wah, ada sesuatu!',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.primary)),
              ] else
                _Reveal(
                    results: result,
                    onDone: () => Navigator.pop(context, result)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Reveal extends StatelessWidget {
  final List<PetGrant> results;
  final VoidCallback onDone;
  const _Reveal({required this.results, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final single = results.length == 1;
    final stored = results.where((g) => !g.equipped).length;
    final note = stored == 0
        ? 'Langsung dipasang di lahanmu.'
        : stored == results.length
            ? 'Disimpan di Penyimpanan.'
            : '${results.length - stored} dipasang, $stored ke Penyimpanan.';
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(single ? 'Pet baru didapat!' : '${results.length} pet baru didapat!',
          style: TextStyle(
              fontSize: 19, fontWeight: FontWeight.w800, color: c.primary)),
      const SizedBox(height: 16),
      if (single)
        _RevealCard(grant: results.first, big: true)
      else
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: .72,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final g in results) _RevealCard(grant: g)],
        ),
      const SizedBox(height: 12),
      Text(note, style: TextStyle(fontSize: 12, color: c.textMuted)),
      const SizedBox(height: 18),
      BrandButton(label: 'Oke, Mantap!', expand: true, onTap: onDone),
    ]);
  }
}

class _RevealCard extends StatelessWidget {
  final PetGrant grant;
  final bool big;
  const _RevealCard({required this.grant, this.big = false});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final sp = grant.species;
    final col = tierColor(c, sp.tier);
    final img = Container(
      padding: EdgeInsets.all(big ? 10 : 3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: col.withOpacity(.1),
        boxShadow: [
          BoxShadow(
              color: col.withOpacity(sp.tier == PetTier.common ? .2 : .45),
              blurRadius: big ? 28 : 10)
        ],
      ),
      child: PetImage(sp, size: big ? 140 : 44),
    );
    if (!big) {
      return Semantics(
        label: '${sp.name}, ${sp.tier.label}',
        child: Column(children: [
          img,
          const SizedBox(height: 4),
          Container(
            height: 4,
            width: 28,
            decoration: BoxDecoration(
                gradient: tierGradient(c, sp.tier),
                borderRadius: BorderRadius.circular(2)),
          ),
        ]),
      );
    }
    return Column(children: [
      Stack(alignment: Alignment.center, children: [
        if (sp.tier == PetTier.legend)
          const Positioned.fill(child: _LegendSparkles()),
        img,
      ]),
      const SizedBox(height: 14),
      TierBadge(sp.tier),
      const SizedBox(height: 8),
      Text(sp.name,
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800, color: c.textPrimary)),
      const SizedBox(height: 4),
      Text(sp.tier.rangeLabel,
          style: TextStyle(fontSize: 12, color: c.textMuted)),
    ]);
  }
}

class _LegendSparkles extends StatefulWidget {
  const _LegendSparkles();
  @override
  State<_LegendSparkles> createState() => _LegendSparklesState();
}

class _LegendSparklesState extends State<_LegendSparkles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = .3;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => CustomPaint(
          painter: _SparklePainter(t: _c.value, color: c.tierLegendA)),
    );
  }
}
