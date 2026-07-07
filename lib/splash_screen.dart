import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// SPLASH SCREEN — D'Mals Signature
//
// Urutan animasi:
//   0.0s  → layar tampil (bg cream)
//   0.3s  → logo mulai fade-in + scale up halus
//   1.4s  → logo sudah penuh terlihat, pause sebentar
//   2.0s  → tagline muncul fade kecil
//   2.2s  → nama "D'Mals Signature" mulai diketik huruf per huruf (kiri→kanan)
//   4.2s  → semua teks tampil, shimmer gold sweep sekali
//   4.8s  → seluruh layar fade out → ke HomePage
// ═══════════════════════════════════════════════════════════════════════════════

class SplashScreen extends StatefulWidget {
  final Widget nextPage;
  const SplashScreen({super.key, required this.nextPage});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── Controllers ─────────────────────────────────────────────────────────────
  late final AnimationController _logoCtrl;
  late final AnimationController _taglineCtrl;
  late final AnimationController _typeCtrl;
  late final AnimationController _shimmerCtrl;
  late final AnimationController _exitCtrl;

  // ── Animations ──────────────────────────────────────────────────────────────
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineFade;
  late final Animation<double> _typeProgress; // 0.0 → 1.0
  late final Animation<double> _shimmerAnim;
  late final Animation<double> _exitFade;

  // ── State ───────────────────────────────────────────────────────────────────
  static const _appName = "D'Mals Signature";
  static const _tagline = "Freshly Baked with Love";

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startSequence();
  }

  void _setupAnimations() {
    // Logo fade + scale
    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack));

    // Tagline fade
    _taglineCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _taglineFade =
        CurvedAnimation(parent: _taglineCtrl, curve: Curves.easeOut);

    // Typewriter — durasi total karakter × delay per karakter
    const totalMs = _appName.length * 80 + 200;
    _typeCtrl = AnimationController(
        vsync: this, duration: Duration(milliseconds: totalMs));
    _typeProgress =
        CurvedAnimation(parent: _typeCtrl, curve: Curves.easeInOut);

    // Shimmer sweep
    _shimmerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _shimmerAnim =
        CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut);

    // Exit fade-out
    _exitCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _exitFade = Tween<double>(begin: 1.0, end: 0.0)
        .animate(CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));
  }

  Future<void> _startSequence() async {
    // Step 1 — logo fade + scale in (delay 300ms)
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _logoCtrl.forward();

    // Step 2 — tagline muncul setelah logo selesai + 300ms
    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    _taglineCtrl.forward();

    // Step 3 — typewriter nama app mulai (200ms setelah tagline)
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    _typeCtrl.forward();

    // Step 4 — tunggu typewriter selesai lalu shimmer
    await Future.delayed(
        Duration(milliseconds: _appName.length * 80 + 400));
    if (!mounted) return;
    _shimmerCtrl.forward();

    // Step 5 — tunggu shimmer lalu exit
    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    _exitCtrl.forward();

    // Step 6 — navigate
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, a, __) => widget.nextPage,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _taglineCtrl.dispose();
    _typeCtrl.dispose();
    _shimmerCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF6EF), // cream warm
        body: AnimatedBuilder(
          animation: Listenable.merge([
            _logoCtrl,
            _taglineCtrl,
            _typeCtrl,
            _shimmerCtrl,
            _exitCtrl,
          ]),
          builder: (ctx, _) {
            return FadeTransition(
              opacity: _exitFade,
              child: Stack(
                children: [
                  // ── Background subtle grain texture via gradient ──────────
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 1.2,
                          colors: [
                            const Color(0xFFFFFDF8),
                            const Color(0xFFF5EDD8).withOpacity(0.6),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // ── Dekoratif lingkaran blur ─────────────────────────────
                  Positioned(
                    top: -80,
                    left: -60,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFD4A853).withOpacity(0.07),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -100,
                    right: -80,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFD4A853).withOpacity(0.06),
                      ),
                    ),
                  ),

                  // ── Konten utama ─────────────────────────────────────────
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Logo ───────────────────────────────────────────
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: _buildLogo(size),
                          ),
                        ),

                        const SizedBox(height: 32),

                        // ── Tagline ────────────────────────────────────────
                        FadeTransition(
                          opacity: _taglineFade,
                          child: _buildTagline(),
                        ),

                        const SizedBox(height: 10),

                        // ── Nama App dengan Typewriter ─────────────────────
                        _buildAppNameTypewriter(),

                        const SizedBox(height: 48),

                        // ── Dot loader / loading indicator ─────────────────
                        FadeTransition(
                          opacity: _taglineFade,
                          child: _buildDotLoader(),
                        ),
                      ],
                    ),
                  ),

                  // ── Versi / kredit kecil di bawah ───────────────────────
                  Positioned(
                    bottom: 32,
                    left: 0,
                    right: 0,
                    child: FadeTransition(
                      opacity: _taglineFade,
                      child: Text(
                        'v1.0.0  ·  Handcrafted with 🥐',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: const Color(0xFF9E8C7E).withOpacity(0.7),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Logo Widget ─────────────────────────────────────────────────────────────
  Widget _buildLogo(Size size) {
    final logoSize = size.width * 0.42;
    return Container(
      width: logoSize,
      height: logoSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.transparent,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4A853).withOpacity(0.18 * _logoFade.value),
            blurRadius: 40,
            spreadRadius: 8,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Image.asset(
        'assets/icon.png',
        fit: BoxFit.contain,
        errorBuilder: (ctx, e, s) => Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFFAF6EF),
            border: Border.all(
              color: const Color(0xFFD4A853).withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: const Center(
            child: Text('🥐', style: TextStyle(fontSize: 72)),
          ),
        ),
      ),
    );
  }

  // ── Tagline ─────────────────────────────────────────────────────────────────
  Widget _buildTagline() {
    return Column(children: [
      // Garis dekoratif kiri-kanan
      Row(mainAxisSize: MainAxisSize.min, children: [
        _decorLine(),
        const SizedBox(width: 12),
        Text(
          _tagline.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Color(0xFFB08A4E),
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(width: 12),
        _decorLine(),
      ]),
    ]);
  }

  Widget _decorLine() => Container(
        width: 28,
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFD4A853).withOpacity(0.0),
              const Color(0xFFD4A853),
            ],
          ),
        ),
      );

  // ── Typewriter Nama App ──────────────────────────────────────────────────────
  Widget _buildAppNameTypewriter() {
    // Hitung berapa karakter yang sudah "diketik"
    final charCount =
        (_typeProgress.value * _appName.length).floor().clamp(0, _appName.length);
    final displayed = _appName.substring(0, charCount);
    final remaining = _appName.substring(charCount);

    // Shimmer sweep — nilai 0.0..1.0 dari kiri ke kanan
    final shimmer = _shimmerAnim.value;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          if (shimmer <= 0.01) {
            // Sebelum shimmer: warna solid cokelat-emas
            return const LinearGradient(
              colors: [Color(0xFF5C3A1E), Color(0xFF5C3A1E)],
            ).createShader(bounds);
          }
          // Saat shimmer sweep
          final sweep = shimmer * 1.6 - 0.3;
          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [
              (sweep - 0.25).clamp(0.0, 1.0),
              sweep.clamp(0.0, 1.0),
              (sweep + 0.25).clamp(0.0, 1.0),
            ],
            colors: [
              const Color(0xFF5C3A1E),
              const Color(0xFFE8C06A),
              const Color(0xFF5C3A1E),
            ],
          ).createShader(bounds);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            // Karakter yang sudah diketik
            Text(
              displayed,
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 34,
                fontWeight: FontWeight.w400,
                color: Color(0xFF5C3A1E),
                letterSpacing: 1.2,
                height: 1.2,
              ),
            ),
            // Karakter yang belum diketik (transparan — hanya placeholder)
            Opacity(
              opacity: 0.0,
              child: Text(
                remaining,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 34,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF5C3A1E),
                  letterSpacing: 1.2,
                  height: 1.2,
                ),
              ),
            ),
            // Kursor berkedip saat mengetik
            if (charCount < _appName.length) _buildCursor(),
          ],
        ),
      ),
    );
  }

  // ── Cursor berkedip ──────────────────────────────────────────────────────────
  Widget _buildCursor() {
    return _BlinkingCursor();
  }

  // ── Dot Loader ───────────────────────────────────────────────────────────────
  Widget _buildDotLoader() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: _AnimatedDot(index: i),
        );
      }),
    );
  }
}

// ─── Blinking Cursor Widget ──────────────────────────────────────────────────
class _BlinkingCursor extends StatefulWidget {
  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 530));
    _anim = Tween<double>(begin: 1.0, end: 0.0).animate(_ctrl);
    _ctrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 2,
        height: 32,
        margin: const EdgeInsets.only(left: 2, bottom: 2),
        decoration: BoxDecoration(
          color: const Color(0xFFD4A853),
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

// ─── Animated Dot (bounce) ───────────────────────────────────────────────────
class _AnimatedDot extends StatefulWidget {
  final int index;
  const _AnimatedDot({required this.index});

  @override
  State<_AnimatedDot> createState() => _AnimatedDotState();
}

class _AnimatedDotState extends State<_AnimatedDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _anim = Tween<double>(begin: 0.0, end: -8.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));

    Future.delayed(Duration(milliseconds: widget.index * 140), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (ctx, _) => Transform.translate(
        offset: Offset(0, _anim.value),
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFD4A853)
                .withOpacity(0.5 + 0.5 * _ctrl.value),
          ),
        ),
      ),
    );
  }
}
