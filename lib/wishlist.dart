import 'package:flutter/material.dart';
import 'app_state.dart';
import 'keranjang.dart';
import 'theme_manager.dart';

class WishlistPage extends StatefulWidget {
  final VoidCallback? onUpdate;
  const WishlistPage({super.key, this.onUpdate});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage>
    with SingleTickerProviderStateMixin {
  final _wm = WishlistManager.instance;
  final _cm = CartManager.instance;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380))
      ..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    setState(() {});
    widget.onUpdate?.call();
  }

  void _removeFromWishlist(BreadProduct p, AdaptiveColors c) {
    _wm.remove(p);
    _refresh();
    _showSnack('🤍  ${p.name} dihapus dari wishlist', c);
  }

  void _addToCartFromWishlist(BreadProduct p, int qty, AdaptiveColors c) {
    if (!_cm.contains(p)) {
      for (int i = 0; i < qty; i++) _cm.add(p);
    } else {
      final diff = qty - _cm.quantityOf(p);
      if (diff > 0) {
        for (int i = 0; i < diff; i++) _cm.increment(p);
      }
    }
    _refresh();
    _showSnack('🛍  ${qty}x ${p.name} masuk ke keranjang', c);
  }

  void _showSnack(String msg, AdaptiveColors c) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text(msg, style: TextStyle(color: c.cardBg, fontSize: 13)),
    ));
  }

  void _goToKeranjang() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, __) => KeranjangPage(onUpdate: widget.onUpdate),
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
    return ListenableBuilder(
      listenable: ThemeManager.instance,
      builder: (ctx, _) {
        final c = AdaptiveColors(ctx);
        return Scaffold(
          backgroundColor: c.background,
          body: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: Column(children: [
                _buildHeader(c),
                if (_wm.items.isNotEmpty) _buildSummaryBar(c),
                const SizedBox(height: 8),
                Expanded(
                  child:
                      _wm.items.isEmpty ? _buildEmptyState(c) : _buildList(c),
                ),
              ]),
            ),
          ),
          bottomNavigationBar: _buildBottomNav(c),
        );
      },
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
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
          Text('Wishlist Roti 🤍',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                  letterSpacing: -0.5)),
          Text('Simpan roti favoritmu di sini',
              style: TextStyle(fontSize: 12, color: c.textMuted)),
        ]),
      ]),
    );
  }

  Widget _buildSummaryBar(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(children: [
          _chip('Total Item', '${_wm.count} roti', Icons.bakery_dining_rounded,
              c),
          Container(
              width: 1,
              height: 36,
              color: c.cardBg.withOpacity(0.15),
              margin: const EdgeInsets.symmetric(horizontal: 20)),
          _chip('Estimasi Harga', 'Rp ${_wm.totalPrice}k',
              Icons.receipt_long_outlined, c),
        ]),
      ),
    );
  }

  Widget _chip(String label, String value, IconData icon, AdaptiveColors c) {
    return Expanded(
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: c.cardBg.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: c.cardBg, size: 18),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  color: c.cardBg.withOpacity(0.6),
                  letterSpacing: 0.3)),
          Text(value,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: c.cardBg)),
        ]),
      ]),
    );
  }

  Widget _buildList(AdaptiveColors c) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 10),
        child: Text('Item Tersimpan',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: c.primary,
                letterSpacing: -0.2)),
      ),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          physics: const BouncingScrollPhysics(),
          itemCount: _wm.items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (ctx, i) => _WishlistCard(
            product: _wm.items[i],
            onRemove: () => _removeFromWishlist(_wm.items[i], c),
            onAddToCart: (qty) => _addToCartFromWishlist(_wm.items[i], qty, c),
            onGoToCart: _goToKeranjang,
            cartQty: _cm.quantityOf(_wm.items[i]),
            c: c,
          ),
        ),
      ),
    ]);
  }

  Widget _buildEmptyState(AdaptiveColors c) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            color: c.accent.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child:
              const Center(child: Text('🤍', style: TextStyle(fontSize: 42))),
        ),
        const SizedBox(height: 20),
        Text('Wishlist masih kosong',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: c.primary)),
        const SizedBox(height: 6),
        Text('Tambahkan roti favorit kamu\ndari halaman menu utama',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.textMuted, height: 1.5)),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: () => Navigator.popUntil(context, (route) => route.isFirst),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('Lihat Menu',
                style: TextStyle(
                    color: c.cardBg,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
        ),
      ]),
    );
  }

  Widget _buildBottomNav(AdaptiveColors c) {
    final icons = [
      Icons.home_outlined,
      Icons.favorite_rounded,
      Icons.shopping_bag_outlined,
    ];
    final badges = [0, 0, _cm.totalItems];

    return Container(
      decoration: BoxDecoration(
        color: c.navBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: c.primary.withOpacity(0.15),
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
              final active = index == 1;
              return GestureDetector(
                onTap: () {
                  if (index == 0) {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  } else if (index == 2) {
                    _goToKeranjang();
                  }
                },
                behavior: HitTestBehavior.opaque,
                child: Stack(clipBehavior: Clip.none, children: [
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
                                      fontWeight: FontWeight.w700))),
                        )),
                ]),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// WISHLIST CARD
// ═══════════════════════════════════════════════════════════════════════════════
class _WishlistCard extends StatefulWidget {
  final BreadProduct product;
  final VoidCallback onRemove;
  final void Function(int qty) onAddToCart;
  final VoidCallback onGoToCart;
  final int cartQty;
  final AdaptiveColors c;

  const _WishlistCard({
    required this.product,
    required this.onRemove,
    required this.onAddToCart,
    required this.onGoToCart,
    required this.cartQty,
    required this.c,
  });

  @override
  State<_WishlistCard> createState() => _WishlistCardState();
}

class _WishlistCardState extends State<_WishlistCard> {
  late int _qty;

  @override
  void initState() {
    super.initState();
    _qty = widget.cartQty > 0 ? widget.cartQty : 1;
  }

  @override
  void didUpdateWidget(_WishlistCard old) {
    super.didUpdateWidget(old);
    if (old.cartQty != widget.cartQty && widget.cartQty > 0) {
      _qty = widget.cartQty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final c = widget.c;
    final subtotal = p.priceValue * _qty;
    final alreadyInCart = widget.cartQty > 0;

    return Dismissible(
      key: ValueKey(p.name),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => widget.onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: c.errorRedLight,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_outline_rounded, color: c.errorRed, size: 26),
      ),
      child: Container(
        decoration: BoxDecoration(
          color:
              p.bgTint.withOpacity(ThemeManager.instance.isDark ? 0.15 : 1.0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                  child: Text(p.emoji, style: const TextStyle(fontSize: 32))),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.primary)),
                    const SizedBox(height: 2),
                    Text(p.subtitle,
                        style: TextStyle(fontSize: 11, color: c.textMuted)),
                    const SizedBox(height: 6),
                    Text(p.price,
                        style: TextStyle(fontSize: 12, color: c.textMuted)),
                    Text('Rp ${subtotal}k',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.primary)),
                  ]),
            ),
            const SizedBox(width: 10),
            Column(mainAxisSize: MainAxisSize.min, children: [
              GestureDetector(
                onTap: widget.onRemove,
                child: Container(
                  width: 36,
                  height: 30,
                  decoration: BoxDecoration(
                    color: c.errorRedLight,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child:
                      Icon(Icons.favorite_rounded, color: c.errorRed, size: 15),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: Column(children: [
                  GestureDetector(
                    onTap: () => setState(() => _qty++),
                    child: Container(
                      width: 36,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(11),
                          topRight: Radius.circular(11),
                        ),
                      ),
                      child: Icon(Icons.add_rounded, color: c.cardBg, size: 15),
                    ),
                  ),
                  SizedBox(
                      height: 28,
                      child: Center(
                          child: Text('$_qty',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: c.primary)))),
                  GestureDetector(
                    onTap: () {
                      if (_qty > 1) setState(() => _qty--);
                    },
                    child: Container(
                      width: 36,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _qty > 1
                            ? c.accent.withOpacity(0.5)
                            : c.accent.withOpacity(0.2),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(11),
                          bottomRight: Radius.circular(11),
                        ),
                      ),
                      child: Icon(Icons.remove_rounded,
                          color: _qty > 1 ? c.primary : c.textMuted, size: 15),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  if (alreadyInCart)
                    widget.onGoToCart();
                  else
                    widget.onAddToCart(_qty);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 36,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: alreadyInCart ? const Color(0xFF66BB6A) : c.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    alreadyInCart
                        ? Icons.shopping_cart_rounded
                        : Icons.add_shopping_cart_rounded,
                    color: c.cardBg,
                    size: 16,
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
