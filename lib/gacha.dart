import 'dart:math';
import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'rewards_service.dart';

class GachaPage extends StatefulWidget {
  const GachaPage({super.key});

  @override
  State<GachaPage> createState() => _GachaPageState();
}

class _GachaPageState extends State<GachaPage>
    with SingleTickerProviderStateMixin {
  final _rs = RewardsService.instance;

  bool _loading = true;
  bool _spinning = false;
  int _ticketBalance = 0;
  List<GachaPrizeModel> _prizes = [];

  late AnimationController _spinCtrl;
  Animation<double> _spinAnim = const AlwaysStoppedAnimation(0);
  double _currentAngle = 0;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );
    _load();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      _rs.getGachaTicketBalance(),
      _rs.getGachaPrizes(),
    ]);
    if (!mounted) return;
    setState(() {
      _ticketBalance = results[0] as int;
      _prizes = results[1] as List<GachaPrizeModel>;
      _loading = false;
    });
  }

  Future<void> _spin() async {
    if (_spinning || _prizes.isEmpty) return;
    if (_ticketBalance < 1) {
      _showSnack('Tiket gacha kamu habis. Belanja dulu yuk! 🍞', isError: true);
      return;
    }

    setState(() => _spinning = true);

    final result = await _rs.playGacha(_prizes);

    if (!mounted) return;

    if (!result.success || result.prize == null) {
      setState(() => _spinning = false);
      _showSnack(result.message, isError: true);
      return;
    }

    // ── Hitung sudut target supaya pointer (di atas, jam 12) berhenti
    // tepat di tengah slice pemenang ──
    final sliceAngle = 2 * pi / _prizes.length;
    final winnerIndex = result.index;
    final targetSliceCenter = winnerIndex * sliceAngle + sliceAngle / 2;

    const extraSpins = 6; // jumlah putaran penuh ekstra biar dramatis
    final targetAngle =
        (extraSpins * 2 * pi) + (2 * pi - targetSliceCenter) - pi / 2;

    _spinAnim = Tween<double>(
      begin: _currentAngle,
      end: _currentAngle + targetAngle,
    ).animate(CurvedAnimation(
      parent: _spinCtrl,
      curve: Curves.easeOutCubic,
    ));

    _spinCtrl.reset();
    await _spinCtrl.forward();

    if (!mounted) return;
    _currentAngle = (_currentAngle + targetAngle) % (2 * pi);
    setState(() {
      _spinning = false;
      _ticketBalance -= 1;
    });

    _showResultDialog(result.prize!);
  }

  void _showResultDialog(GachaPrizeModel prize) {
    final c = AdaptiveColors(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: c.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: (prize.isZonk ? c.errorRed : c.successGreen)
                    .withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                  child: Text(prize.emoji,
                      style: const TextStyle(fontSize: 40))),
            ),
            const SizedBox(height: 20),
            Text(
              prize.isZonk ? 'Yah, Zonk! 😢' : 'Selamat! 🎉',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: c.primary),
            ),
            const SizedBox(height: 8),
            Text(
              prize.isZonk
                  ? 'Belum rezeki kali ini. Coba lagi lain waktu ya!'
                  : 'Kamu mendapatkan ${prize.label} yang langsung\nditambahkan ke saldo poin kamu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.textMuted, height: 1.5),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text('Oke, Mengerti',
                      style: TextStyle(
                          color: c.cardBg,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    final c = AdaptiveColors(context);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? c.errorRed : c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text(msg, style: const TextStyle(color: Colors.white, fontSize: 13)),
    ));
  }

  void _openHistory() {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, __) => const GachaHistoryPage(),
        transitionsBuilder: (ctx2, a, _s, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: c.primary))
            : Column(children: [
                _buildHeader(c),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Column(children: [
                      const SizedBox(height: 8),
                      _buildTicketBadge(c),
                      const SizedBox(height: 24),
                      _buildWheel(c),
                      const SizedBox(height: 28),
                      _buildSpinButton(c),
                      const SizedBox(height: 20),
                      _buildLegend(c),
                    ]),
                  ),
                ),
              ]),
      ),
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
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
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Roda Tiket 🎫',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                    letterSpacing: -0.5)),
            Text('Bagian dari Minigame · putar & menangkan poin',
                style: TextStyle(fontSize: 11, color: c.textMuted)),
          ]),
        ),
        GestureDetector(
          onTap: _openHistory,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Icon(Icons.history_rounded, size: 18, color: c.primary),
          ),
        ),
      ]),
    );
  }

  Widget _buildTicketBadge(AdaptiveColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: c.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: c.primary.withOpacity(0.15)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Text('🎫', style: TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text('Tiket Gacha: ',
            style: TextStyle(fontSize: 13, color: c.textMuted)),
        Text('$_ticketBalance',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: c.primary)),
      ]),
    );
  }

  Widget _buildWheel(AdaptiveColors c) {
    const wheelSize = 290.0;
    return SizedBox(
      width: wheelSize,
      height: wheelSize + 24,
      child: Stack(alignment: Alignment.topCenter, clipBehavior: Clip.none, children: [
        // Roda
        Positioned(
          top: 24,
          child: AnimatedBuilder(
            animation: _spinCtrl,
            builder: (ctx, child) {
              final angle = _spinning ? _spinAnim.value : _currentAngle;
              return Transform.rotate(
                angle: angle,
                child: child,
              );
            },
            child: Container(
              width: wheelSize,
              height: wheelSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: c.primary.withOpacity(0.25),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _WheelPainter(prizes: _prizes, c: c),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
        // Pin tengah
        Positioned(
          top: 24 + wheelSize / 2 - 22,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.cardBg,
              border: Border.all(color: c.primary, width: 3),
            ),
            child: Center(
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.primary,
                ),
              ),
            ),
          ),
        ),
        // Pointer segitiga di atas
        Positioned(
          top: 0,
          child: CustomPaint(
            size: const Size(28, 30),
            painter: _PointerPainter(color: c.errorRed),
          ),
        ),
      ]),
    );
  }

  Widget _buildSpinButton(AdaptiveColors c) {
    final disabled = _spinning || _ticketBalance < 1;
    return GestureDetector(
      onTap: disabled ? null : _spin,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
        decoration: BoxDecoration(
          color: disabled ? c.border : c.primary,
          borderRadius: BorderRadius.circular(30),
          boxShadow: disabled
              ? []
              : [
                  BoxShadow(
                    color: c.primary.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (_spinning)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: c.cardBg),
            )
          else
            Icon(Icons.casino_rounded,
                size: 20, color: disabled ? c.textMuted : c.cardBg),
          const SizedBox(width: 10),
          Text(
            _spinning
                ? 'Memutar...'
                : (_ticketBalance < 1 ? 'Tiket Habis' : 'Putar Sekarang'),
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: disabled ? c.textMuted : c.cardBg),
          ),
        ]),
      ),
    );
  }

  Widget _buildLegend(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.info_outline_rounded, size: 15, color: c.primary),
            const SizedBox(width: 8),
            Text('Cara Dapat Tiket',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
          ]),
          const SizedBox(height: 8),
          Text(
            'Setiap 1x checkout (berapa pun jumlah produknya) kamu otomatis dapat 1 tiket gacha. Hadiah berupa poin acak, tapi hati-hati ada kemungkinan zonk!',
            style: TextStyle(fontSize: 12, color: c.textMuted, height: 1.5),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTER — RODA GACHA (WHEEL OF FORTUNE)
// ═══════════════════════════════════════════════════════════════════════════════
class _WheelPainter extends CustomPainter {
  final List<GachaPrizeModel> prizes;
  final AdaptiveColors c;

  _WheelPainter({required this.prizes, required this.c});

  @override
  void paint(Canvas canvas, Size size) {
    if (prizes.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sliceAngle = 2 * pi / prizes.length;

    for (int i = 0; i < prizes.length; i++) {
      final prize = prizes[i];
      final startAngle = i * sliceAngle;
      final color = _hexToColor(prize.colorHex);

      final paint = Paint()..color = color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        paint,
      );

      // Garis pemisah antar slice
      final borderPaint = Paint()
        ..color = Colors.white.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sliceAngle,
        true,
        borderPaint,
      );

      // Label teks + emoji di tengah slice
      final midAngle = startAngle + sliceAngle / 2;
      final textRadius = radius * 0.62;
      final textCenter = Offset(
        center.dx + textRadius * cos(midAngle),
        center.dy + textRadius * sin(midAngle),
      );

      final textColor = _isLight(color) ? Colors.black87 : Colors.white;

      final tp = TextPainter(
        text: TextSpan(children: [
          TextSpan(
              text: '${prize.emoji}\n',
              style: const TextStyle(fontSize: 16)),
          TextSpan(
            text: prize.isZonk ? 'Zonk' : prize.label.replaceAll(' Poin', ''),
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: textColor),
          ),
        ]),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      tp.layout(maxWidth: radius * 0.55);

      canvas.save();
      canvas.translate(textCenter.dx, textCenter.dy);
      canvas.rotate(midAngle + pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Outline luar roda
    final outerPaint = Paint()
      ..color = c.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius - 2, outerPaint);
  }

  Color _hexToColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    return Color(int.parse('FF$cleaned', radix: 16));
  }

  bool _isLight(Color color) {
    final luminance =
        (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
    return luminance > 0.6;
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) =>
      oldDelegate.prizes != prizes;
}

class _PointerPainter extends CustomPainter {
  final Color color;
  _PointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawShadow(path, Colors.black26, 3, false);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════════
// HALAMAN RIWAYAT GACHA
// ═══════════════════════════════════════════════════════════════════════════════
class GachaHistoryPage extends StatefulWidget {
  const GachaHistoryPage({super.key});

  @override
  State<GachaHistoryPage> createState() => _GachaHistoryPageState();
}

class _GachaHistoryPageState extends State<GachaHistoryPage> {
  List<GachaHistoryEntry> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final h = await RewardsService.instance.getGachaHistory();
    if (!mounted) return;
    setState(() {
      _history = h;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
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
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Riwayat Gacha',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: c.primary,
                        letterSpacing: -0.5)),
                Text('${_history.length} kali putar',
                    style: TextStyle(fontSize: 12, color: c.textMuted)),
              ]),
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
                  child:
                      Icon(Icons.refresh_rounded, size: 18, color: c.primary),
                ),
              ),
            ]),
          ),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: c.primary))
                : _history.isEmpty
                    ? _buildEmpty(c)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: _history.length,
                        separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) => _card(_history[i], c),
                      ),
          ),
        ]),
      ),
    );
  }

  Widget _buildEmpty(AdaptiveColors c) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 84,
          height: 84,
          decoration:
              BoxDecoration(color: c.accent.withOpacity(0.3), shape: BoxShape.circle),
          child: const Center(child: Text('🎰', style: TextStyle(fontSize: 38))),
        ),
        const SizedBox(height: 18),
        Text('Belum pernah main gacha',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: c.primary)),
        const SizedBox(height: 4),
        Text('Belanja dulu untuk dapat tiket gacha!',
            style: TextStyle(fontSize: 12, color: c.textMuted)),
      ]),
    );
  }

  Widget _card(GachaHistoryEntry e, AdaptiveColors c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: (e.isZonk ? c.errorRed : c.successGreen).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
              child: Text(e.isZonk ? '😢' : '🎁',
                  style: const TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.prizeLabel,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary)),
            const SizedBox(height: 2),
            Text(_formatDateTime(e.createdAt),
                style: TextStyle(fontSize: 11, color: c.textMuted)),
          ]),
        ),
        if (!e.isZonk)
          Text('+${e.pointsWon}',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: c.successGreen))
        else
          Text('Zonk',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: c.errorRed)),
      ]),
    );
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $h:$m WIB';
  }
}
