import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_state.dart';
import 'auth_service.dart';
import 'wishlist.dart';
import 'keranjang.dart';
import 'profile.dart';
import 'login.dart';
import 'theme_manager.dart';
import 'splash_screen.dart';
import 'minigame/minigame_demo.dart';
import 'minigame/minigame_page.dart';
import 'minigame/minigame_repository.dart';
import 'rewards_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://jwojjaugjrzdklcsknsh.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp3b2pqYXVnanJ6ZGtsY3NrbnNoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczNDE4MjQsImV4cCI6MjA5MjkxNzgyNH0.LGWJHQ3tdhSPA7iFssjRBmlXokOGcG_lQOanGH7i7KM',
  );

  await AuthService.instance.restoreSession();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  runApp(const RotianApp());
}

// ═══════════════════════════════════════════════════════════════════════════════
// PROMO DATA
// ═══════════════════════════════════════════════════════════════════════════════
class PromoItem {
  final String title;
  final String subtitle;
  final String emoji;
  final Color colorA;
  final Color colorB;
  final String badge;

  const PromoItem({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.colorA,
    required this.colorB,
    required this.badge,
  });
}

const _promos = [
  PromoItem(
    title: 'Diskon 20%',
    subtitle: 'Diskon spesial Pojok Eropa hari ini',
    emoji: '🥐',
    colorA: Color(0xFF5C4A1E),
    colorB: Color(0xFFF5EAC8),
    badge: 'HARI INI',
  ),
  PromoItem(
    title: 'Beli 3 Gratis 1',
    subtitle: 'Pojok Manis beli 3 gratis 1',
    emoji: '🍫',
    colorA: Color(0xFF7B3F00),
    colorB: Color(0xFFFFEDD5),
    badge: 'SPESIAL',
  ),
  PromoItem(
    title: 'Happy Hour',
    subtitle: 'Semua roti 15% off pagi hari',
    emoji: '🌅',
    colorA: Color(0xFF4A148C),
    colorB: Color(0xFFCE93D8),
    badge: '07.00–09.00',
  ),
  PromoItem(
    title: 'Member Spesial',
    subtitle: 'Poin 2x untuk Choco Lava Bun',
    emoji: '🍞',
    colorA: Color(0xFF1B5E20),
    colorB: Color(0xFFA5D6A7),
    badge: 'MEMBER',
  ),
  PromoItem(
    title: 'Weekend Deal',
    subtitle: 'Croissant diskon 25% setiap weekend',
    emoji: '🥐',
    colorA: Color(0xFFE65100),
    colorB: Color(0xFFFFCC80),
    badge: 'WEEKEND',
  ),
  PromoItem(
    title: 'New Arrival',
    subtitle: 'Coba Apple Turnover terbaru!',
    emoji: '🍎',
    colorA: Color(0xFF880E4F),
    colorB: Color(0xFFF48FB1),
    badge: 'BARU',
  ),
  PromoItem(
    title: 'Paket Hemat',
    subtitle: 'Croissant + Kopi Rp 45k saja',
    emoji: '☕',
    colorA: Color(0xFF006064),
    colorB: Color(0xFF80DEEA),
    badge: 'BUNDLING',
  ),
  PromoItem(
    title: 'Gratis Ongkir',
    subtitle: 'Min. order 3 roti',
    emoji: '🛵',
    colorA: Color(0xFF37474F),
    colorB: Color(0xFFB0BEC5),
    badge: 'DELIVERY',
  ),
  PromoItem(
    title: 'Loyalty Bonus',
    subtitle: '10 roti = 1 roti gratis',
    emoji: '🎁',
    colorA: Color(0xFF4E342E),
    colorB: Color(0xFFFFCC80),
    badge: 'REWARD',
  ),
  PromoItem(
    title: 'Flash Sale',
    subtitle: 'Milk Cheese Pillow Rp 12k saja!',
    emoji: '🔥',
    colorA: Color(0xFFB71C1C),
    colorB: Color(0xFFFFCDD2),
    badge: 'FLASH',
  ),
];

// ─── ROOT APP ────────────────────────────────────────────────────────────────
class RotianApp extends StatelessWidget {
  const RotianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeManager.instance,
      builder: (ctx, _) => MaterialApp(
        title: 'Rotian',
        debugShowCheckedModeBanner: false,
        theme: ThemeManager.lightTheme,
        darkTheme: ThemeManager.darkTheme,
        themeMode:
            ThemeManager.instance.isDark ? ThemeMode.dark : ThemeMode.light,
        home: kMinigameDemo
            ? const MinigameDemoHome()
            : const SplashScreen(nextPage: HomePage()),
      ),
    );
  }
}

// ─── HOME PAGE ───────────────────────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncRewards();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Saldo poin & badge notifikasi ikut segar saat app kembali dibuka.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncRewards();
  }

  void _syncRewards() {
    if (!AuthService.instance.isLoggedIn) return;
    RewardsService.instance.watchBalance();
    RewardsService.instance.getPointsBalance();
    MinigameRepository.instance.refreshUnread();
  }

  static const _categoryTabs = [
    'Semua',
    'Pojok Manis',
    'Pojok Daging',
    'Pojok Eropa',
  ];
  int _selectedCategory = 0;
  int _navIndex = 0;

  final _wm = WishlistManager.instance;
  final _cm = CartManager.instance;

  List<BreadProduct> get _filteredProducts {
    if (_selectedCategory == 0) return allProducts;
    return allProducts
        .where((p) => p.category == _categoryTabs[_selectedCategory])
        .toList();
  }

  void _addToWishlist(BreadProduct product) {
    final nowIn = _wm.toggle(product);
    setState(() {});
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(_snackBar(
      nowIn
          ? '❤️  ${product.name} ditambahkan ke wishlist'
          : '🤍  ${product.name} dihapus dari wishlist',
    ));
  }

  void _addToCart(BreadProduct product) {
    _cm.add(product);
    setState(() {});
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(_snackBar('🛍  ${product.name} masuk ke keranjang'));
  }

  SnackBar _snackBar(String msg) {
    final c = AdaptiveColors(context);
    return SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text(msg, style: TextStyle(color: c.cardBg, fontSize: 13)),
    );
  }

  void _navigate(int index) {
    if (index == 0) {
      setState(() => _navIndex = 0);
      return;
    }
    Widget page = index == 1
        ? WishlistPage(onUpdate: () => setState(() {}))
        : KeranjangPage(onUpdate: () => setState(() {}));

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, __) => page,
        transitionsBuilder: (ctx2, a, _s, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final products = _filteredProducts;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(c)),
            SliverToBoxAdapter(child: _buildSearchBar(c)),
            const SliverToBoxAdapter(child: PromoCarousel()),
            SliverToBoxAdapter(child: _buildSectionTitle('Kategori Roti', c)),
            SliverToBoxAdapter(child: _buildCategories(c)),
            if (_selectedCategory > 0)
              SliverToBoxAdapter(child: _buildCategoryHeader(c)),
            SliverToBoxAdapter(child: _buildSectionTitle('Menu Tersedia', c)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _ProductCard(
                    product: products[i],
                    inWishlist: _wm.contains(products[i]),
                    inCart: _cm.contains(products[i]),
                    cartQty: _cm.quantityOf(products[i]),
                    onWishlist: () => _addToWishlist(products[i]),
                    onAdd: () => _addToCart(products[i]),
                    onIncrement: () =>
                        setState(() => _cm.increment(products[i])),
                    onDecrement: () =>
                        setState(() => _cm.decrement(products[i])),
                  ),
                  childCount: products.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio:
                      0.62, // lebih tinggi untuk tampung tombol deskripsi
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(c),
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    final auth = AuthService.instance;
    final user = auth.currentUser;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              user != null
                  ? 'Halo, ${user.fullName.isNotEmpty ? user.fullName.split(' ')[0] : user.username} 🍞'
                  : 'Halo, Pencinta Roti 🍞',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: c.primary,
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text('Roti hangat menantimu hari ini!',
                style: TextStyle(fontSize: 13, color: c.textMuted)),
          ]),
          Row(children: [
            // Tombol Minigame (dulu Kedai Gacha)
            GestureDetector(
              onTap: () {
                if (auth.isLoggedIn) {
                  Navigator.push(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (ctx, a, __) => const MinigamePage(),
                      transitionsBuilder: (ctx2, a, _s, child) =>
                          FadeTransition(
                        opacity: CurvedAnimation(
                            parent: a, curve: Curves.easeInOut),
                        child: child,
                      ),
                      transitionDuration: const Duration(milliseconds: 280),
                    ),
                  ).then((_) => setState(() {}));
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (ctx) => const LoginPage()),
                  ).then((ok) {
                    if (ok == true) {
                      _syncRewards();
                      setState(() {});
                    }
                  });
                }
              },
              child: Container(
                width: 48,
                height: 48,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: c.accent.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(Icons.pets_rounded,
                      size: 22,
                      color: c.primary,
                      semanticLabel: 'Minigame'),
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                if (auth.isLoggedIn) {
                  Navigator.push(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (ctx, a, __) =>
                          ProfilePage(onUpdate: () => setState(() {})),
                      transitionsBuilder: (ctx2, a, _s, child) =>
                          FadeTransition(
                        opacity: CurvedAnimation(
                            parent: a, curve: Curves.easeInOut),
                        child: child,
                      ),
                      transitionDuration: const Duration(milliseconds: 280),
                    ),
                  ).then((_) => setState(() {}));
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (ctx) => const LoginPage()),
                  ).then((ok) {
                    if (ok == true) {
                      _syncRewards();
                      setState(() {});
                    }
                  });
                }
              },
              child: Stack(clipBehavior: Clip.none, children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: c.accent,
                  backgroundImage: user?.avatarPath != null &&
                          File(user!.avatarPath!).existsSync()
                      ? FileImage(File(user.avatarPath!))
                      : null,
                  child: user?.avatarPath == null ||
                          !(File(user?.avatarPath ?? '').existsSync())
                      ? (user != null
                          ? Text(
                              user.username[0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: c.primary,
                              ),
                            )
                          : Icon(Icons.person_outline_rounded,
                              color: c.primary, size: 26))
                      : null,
                ),
                // Badge notifikasi belum dibaca (menu ada di halaman profil)
                Positioned(
                  top: -2,
                  right: -2,
                  child: ValueListenableBuilder<int>(
                    valueListenable: MinigameRepository.instance.unread,
                    builder: (_, unread, __) => unread == 0
                        ? const SizedBox.shrink()
                        : Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: c.errorRed,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: c.background, width: 2),
                            ),
                            child: Text(unread > 9 ? '9+' : '$unread',
                                semanticsLabel: '$unread notifikasi belum dibaca',
                                style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white)),
                          ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: auth.isLoggedIn ? c.successGreen : c.textMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.background, width: 2),
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSearchBar(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(40),
          boxShadow: [
            BoxShadow(
              color: c.accent.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: TextField(
          style: TextStyle(color: c.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Cari roti favoritmu...',
            hintStyle: TextStyle(color: c.textMuted, fontSize: 14),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Icon(Icons.search_rounded, color: c.primary, size: 22),
            ),
            suffixIcon: Container(
              margin: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Icon(Icons.tune_rounded, color: c.cardBg, size: 18),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Text(title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: c.primary,
            letterSpacing: -0.3,
          )),
    );
  }

  // ── CATEGORY HEADER ─────────────────────────────────────────────────────────
  Widget _buildCategoryHeader(AdaptiveColors c) {
    final catIndex = _selectedCategory - 1;
    if (catIndex < 0 || catIndex >= categories.length) {
      return const SizedBox.shrink();
    }
    final cat = categories[catIndex];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: cat.color,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: cat.color.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(children: [
          Text(cat.emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    )),
                const SizedBox(height: 2),
                Text(cat.tagline,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 12,
                    )),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${allProducts.where((p) => p.category == cat.name).length} menu',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildCategories(AdaptiveColors c) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        physics: const BouncingScrollPhysics(),
        itemCount: _categoryTabs.length,
        separatorBuilder: (ctx, i) => const SizedBox(width: 10),
        itemBuilder: (ctx, index) {
          final selected = _selectedCategory == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? c.primary : c.cardBg,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: selected ? c.primary : c.accent,
                  width: 1.2,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: c.primary.withOpacity(0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Text(_categoryTabs[index],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? c.cardBg : c.primary,
                    letterSpacing: 0.2,
                  )),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomNav(AdaptiveColors c) {
    final icons = [
      Icons.home_outlined,
      Icons.favorite_border_rounded,
      Icons.shopping_bag_outlined,
    ];
    final badges = [0, _wm.count, _cm.totalItems];

    return Container(
      decoration: BoxDecoration(
        color: c.navBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: c.accent.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(icons.length, (index) {
              final active = _navIndex == index;
              return GestureDetector(
                onTap: () => _navigate(index),
                behavior: HitTestBehavior.opaque,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: active ? c.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icons[index],
                          size: 24, color: active ? c.cardBg : c.textMuted),
                    ),
                    if (badges[index] > 0)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: c.errorRed,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text('${badges[index]}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                )),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// PROMO CAROUSEL — Auto-scroll + fade+slide animation
// ═══════════════════════════════════════════════════════════════════════════════
class PromoCarousel extends StatefulWidget {
  const PromoCarousel({super.key});

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel>
    with SingleTickerProviderStateMixin {
  final _pageCtrl = PageController(viewportFraction: 0.88);
  int _currentPage = 0;
  Timer? _timer;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();

    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_currentPage + 1) % _promos.length;
      _pageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);

    return Column(children: [
      SizedBox(
        height: 132,
        child: PageView.builder(
          controller: _pageCtrl,
          itemCount: _promos.length,
          onPageChanged: (i) {
            setState(() => _currentPage = i);
            _animCtrl.reset();
            _animCtrl.forward();
          },
          itemBuilder: (ctx, i) {
            final promo = _promos[i];
            final isActive = i == _currentPage;

            return AnimatedScale(
              scale: isActive ? 1.0 : 0.94,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              child: FadeTransition(
                opacity:
                    isActive ? _fadeAnim : const AlwaysStoppedAnimation(0.85),
                child: SlideTransition(
                  position: isActive
                      ? _slideAnim
                      : const AlwaysStoppedAnimation(Offset.zero),
                  child: _PromoCard(promo: promo),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_promos.length, (i) {
          final active = i == _currentPage;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? c.primary : c.accent,
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    ]);
  }
}

class _PromoCard extends StatelessWidget {
  final PromoItem promo;
  const _PromoCard({required this.promo});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [promo.colorA, promo.colorA.withOpacity(0.82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: promo.colorA.withOpacity(0.4),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(children: [
        Positioned(
          right: -24,
          top: -24,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: promo.colorB.withOpacity(0.15),
            ),
          ),
        ),
        Positioned(
          right: 20,
          bottom: -30,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: promo.colorB.withOpacity(0.10),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: 5,
            decoration: BoxDecoration(
              color: promo.colorB.withOpacity(0.6),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                bottomLeft: Radius.circular(22),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: promo.colorB.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: promo.colorB.withOpacity(0.4), width: 1),
                    ),
                    child: Text(promo.badge,
                        style: TextStyle(
                          color: promo.colorB,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        )),
                  ),
                  const SizedBox(height: 8),
                  Text(promo.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.1,
                      )),
                  const SizedBox(height: 4),
                  Text(promo.subtitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 12,
                        height: 1.3,
                      )),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: promo.colorB.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(
                    color: promo.colorB.withOpacity(0.3), width: 1.5),
              ),
              child: Center(
                child: Text(promo.emoji, style: const TextStyle(fontSize: 32)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// PRODUCT DESCRIPTION POPUP
// ═══════════════════════════════════════════════════════════════════════════════
void showProductDescription(BuildContext context, BreadProduct product) {
  final c = AdaptiveColors(context);

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetCtx) => Container(
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Gambar / Emoji produk — ganti imageUrl di BreadProduct untuk foto nyata
          Container(
            width: double.infinity,
            height: 180,
            decoration: BoxDecoration(
              color: c.isDark ? Colors.white.withOpacity(0.05) : product.bgTint,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            child: product.imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: product.imageUrl!.startsWith('http')
                        ? Image.network(
                            product.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, e, s) => Center(
                              child: Text(product.emoji,
                                  style: const TextStyle(fontSize: 80)),
                            ),
                          )
                        : Image.asset(
                            product.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, e, s) => Center(
                              child: Text(product.emoji,
                                  style: const TextStyle(fontSize: 80)),
                            ),
                          ),
                  )
                : Center(
                    child: Text(product.emoji,
                        style: const TextStyle(fontSize: 80)),
                  ),
          ),

          const SizedBox(height: 20),

          // Nama produk
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              product.name,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: c.primary,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Subtitle
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              product.subtitle,
              style: TextStyle(fontSize: 13, color: c.textMuted),
            ),
          ),
          const SizedBox(height: 12),

          // Harga
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: c.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.primary.withOpacity(0.2)),
              ),
              child: Text(
                product.price,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: c.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Divider
          Divider(color: c.border, height: 1),
          const SizedBox(height: 16),

          // Label deskripsi
          Align(
            alignment: Alignment.centerLeft,
            child: Row(children: [
              Icon(Icons.info_outline_rounded, size: 16, color: c.primary),
              const SizedBox(width: 6),
              Text('Tentang Produk',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                  )),
            ]),
          ),
          const SizedBox(height: 10),

          // Deskripsi lengkap
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              product.description,
              style: TextStyle(
                fontSize: 14,
                color: c.textPrimary,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Tombol tutup
          GestureDetector(
            onTap: () => Navigator.pop(sheetCtx),
            child: Container(
              width: double.infinity,
              height: 50,
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text('Tutup',
                    style: TextStyle(
                      color: c.cardBg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    )),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// PRODUCT CARD
// ═══════════════════════════════════════════════════════════════════════════════
class _ProductCard extends StatefulWidget {
  final BreadProduct product;
  final bool inWishlist;
  final bool inCart;
  final int cartQty;
  final VoidCallback onWishlist;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _ProductCard({
    required this.product,
    required this.inWishlist,
    required this.inCart,
    required this.cartQty,
    required this.onWishlist,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final c = AdaptiveColors(context);
    final cardColor = c.isDark ? c.cardBg : p.bgTint;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        child: AnimatedScale(
          scale: _isPressed ? 0.955 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: _isPressed ? cardColor.withOpacity(0.85) : cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isHovered || _isPressed
                    ? c.primary.withOpacity(0.35)
                    : c.border,
                width: _isHovered ? 1.5 : 1.0,
              ),
              boxShadow: _isPressed
                  ? [
                      BoxShadow(
                        color: c.primary.withOpacity(0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ]
                  : _isHovered
                      ? [
                          BoxShadow(
                            color: c.primary.withOpacity(0.18),
                            blurRadius: 20,
                            spreadRadius: 2,
                            offset: const Offset(0, 6),
                          ),
                          BoxShadow(
                            color: c.accent.withOpacity(0.5),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: c.accent.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Gambar/Emoji Area ──────────────────────────────────────
                  Stack(children: [
                    Container(
                      width: double.infinity,
                      height: 76,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? Colors.white.withOpacity(0.07)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: p.imageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: p.imageUrl!.startsWith('http')
                                  ? Image.network(
                                      p.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (ctx, e, s) => Center(
                                        child: AnimatedScale(
                                          scale: _isHovered ? 1.12 : 1.0,
                                          duration:
                                              const Duration(milliseconds: 200),
                                          curve: Curves.easeOut,
                                          child: Text(p.emoji,
                                              style: const TextStyle(
                                                  fontSize: 38)),
                                        ),
                                      ),
                                    )
                                  : Image.asset(
                                      p.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (ctx, e, s) => Center(
                                        child: AnimatedScale(
                                          scale: _isHovered ? 1.12 : 1.0,
                                          duration:
                                              const Duration(milliseconds: 200),
                                          curve: Curves.easeOut,
                                          child: Text(p.emoji,
                                              style: const TextStyle(
                                                  fontSize: 38)),
                                        ),
                                      ),
                                    ),
                            )
                          : Center(
                              child: AnimatedScale(
                                scale: _isHovered ? 1.12 : 1.0,
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOut,
                                child: Text(p.emoji,
                                    style: const TextStyle(fontSize: 38)),
                              ),
                            ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: widget.onWishlist,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color:
                                widget.inWishlist ? c.errorRedLight : c.cardBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: widget.inWishlist
                                  ? c.errorRed.withOpacity(0.3)
                                  : c.border,
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            widget.inWishlist
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 14,
                            color: widget.inWishlist ? c.errorRed : c.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ]),

                  const SizedBox(height: 8),

                  // ── Nama Produk ──────────────────────────────────────────────
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.primary,
                        letterSpacing: -0.2,
                      )),
                  const SizedBox(height: 2),
                  Text(p.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10, color: c.textMuted)),

                  const Spacer(),

                  // ── Harga ───────────────────────────────────────────────────
                  Text(p.price,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.primary,
                      )),
                  const SizedBox(height: 6),

                  // ── TOMBOL DESKRIPSI ────────────────────────────────────────
                  GestureDetector(
                    onTap: () => showProductDescription(context, p),
                    child: Container(
                      width: double.infinity,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? Colors.white.withOpacity(0.07)
                            : c.primary.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: c.primary.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 12, color: c.primary),
                          const SizedBox(width: 4),
                          Text('Deskripsi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: c.primary,
                              )),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // ── Tombol Tambah / Stepper ─────────────────────────────────
                  widget.inCart ? _buildStepper(c) : _buildAddButton(c),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddButton(AdaptiveColors c) {
    return GestureDetector(
      onTap: widget.onAdd,
      child: Container(
        width: double.infinity,
        height: 32,
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(10),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: c.primary.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: c.cardBg, size: 16),
            const SizedBox(width: 4),
            Text('Tambah',
                style: TextStyle(
                    color: c.cardBg,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildStepper(AdaptiveColors c) {
    return Row(children: [
      GestureDetector(
        onTap: widget.onDecrement,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.accent.withOpacity(0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.remove_rounded, size: 14, color: c.primary),
        ),
      ),
      Expanded(
        child: Center(
          child: Text('${widget.cartQty}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.primary,
              )),
        ),
      ),
      GestureDetector(
        onTap: widget.onIncrement,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.add_rounded, size: 14, color: c.cardBg),
        ),
      ),
    ]);
  }
}
