import 'package:flutter/material.dart';
import 'app_state.dart';
import 'auth_service.dart';
import 'wishlist.dart';
import 'theme_manager.dart';
import 'rewards_service.dart';

class KeranjangPage extends StatefulWidget {
  final VoidCallback? onUpdate;
  const KeranjangPage({super.key, this.onUpdate});

  @override
  State<KeranjangPage> createState() => _KeranjangPageState();
}

class _KeranjangPageState extends State<KeranjangPage>
    with SingleTickerProviderStateMixin {
  final _cm = CartManager.instance;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  bool _checkoutLoading = false;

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

  void _goToMain() => Navigator.popUntil(context, (route) => route.isFirst);

  void _goToWishlist() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (ctx, a, __) => WishlistPage(onUpdate: widget.onUpdate),
        transitionsBuilder: (ctx2, a, _s, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  void _removeItem(CartItem item) {
    final c = AdaptiveColors(context);
    _cm.remove(item.product);
    _refresh();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text('🗑  ${item.product.name} dihapus dari keranjang',
          style: TextStyle(color: c.cardBg, fontSize: 13)),
    ));
  }

  // ── Tampilkan bottom sheet pilihan pembayaran ─────────────────────────────
  void _showPaymentSheet() {
    if (_cm.items.isEmpty) return;
    final c = AdaptiveColors(context);
    PaymentMethod? selected;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Judul
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(children: [
                      Icon(Icons.payment_rounded, color: c.primary, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Pilih Metode Pembayaran',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: c.primary,
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'Total: Rp ${_cm.totalPrice}k',
                      style: TextStyle(fontSize: 13, color: c.textMuted),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Daftar metode pembayaran
                  ...paymentMethods.map((pm) {
                    final isSelected = selected?.id == pm.id;
                    return GestureDetector(
                      onTap: () => setSheetState(() => selected = pm),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 5),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? pm.color.withOpacity(0.08)
                              : c.isDark
                                  ? Colors.white.withOpacity(0.04)
                                  : const Color(0xFFFAF8F6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? pm.color : c.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(children: [
                          // Logo / badge metode bayar
                          _paymentLogo(pm, isSelected),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pm.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected ? pm.color : c.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  pm.description,
                                  style: TextStyle(
                                      fontSize: 11, color: c.textMuted),
                                ),
                              ],
                            ),
                          ),
                          // Radio indicator
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? pm.color : c.border,
                                width: isSelected ? 6 : 2,
                              ),
                              color: isSelected ? pm.color : Colors.transparent,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check_rounded,
                                    size: 12, color: Colors.white)
                                : null,
                          ),
                        ]),
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  // Tombol bayar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GestureDetector(
                      onTap: selected == null
                          ? null
                          : () {
                              Navigator.pop(sheetCtx);
                              _checkout(selected!);
                            },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 56,
                        decoration: BoxDecoration(
                          color: selected == null ? c.border : selected!.color,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: selected == null
                              ? []
                              : [
                                  BoxShadow(
                                    color: selected!.color.withOpacity(0.35),
                                    blurRadius: 14,
                                    offset: const Offset(0, 5),
                                  )
                                ],
                        ),
                        child: Center(
                          child: Text(
                            selected == null
                                ? 'Pilih metode dulu'
                                : 'Bayar dengan ${selected!.name}  •  Rp ${_cm.totalPrice}k',
                            style: TextStyle(
                              color:
                                  selected == null ? c.textMuted : Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── Widget logo per metode bayar ──────────────────────────────────────────
  Widget _paymentLogo(PaymentMethod pm, bool isSelected) {
    Widget logoContent;

    switch (pm.id) {
      case 'bca':
        logoContent = _textLogo('BCA', const Color(0xFF006EAF), Colors.white);
        break;
      case 'bri':
        logoContent = _textLogo('BRI', const Color(0xFF003F87), Colors.white);
        break;
      case 'gopay':
        logoContent = _gopayLogo();
        break;
      case 'dana':
        logoContent = _danaLogo();
        break;
      case 'qris':
        logoContent = _qrisLogo();
        break;
      default:
        logoContent = Text(pm.emoji, style: const TextStyle(fontSize: 22));
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 52,
      height: 36,
      decoration: BoxDecoration(
        color: isSelected ? pm.color.withOpacity(0.12) : pm.bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSelected ? pm.color.withOpacity(0.4) : Colors.transparent,
          width: 1,
        ),
      ),
      child: Center(child: logoContent),
    );
  }

  // Logo teks sederhana (BCA, BRI)
  Widget _textLogo(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // GoPay logo (hijau dengan teks)
  Widget _gopayLogo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF00AA5B),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Go',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900)),
          Text('Pay',
              style: TextStyle(
                  color: Color(0xFF00D672),
                  fontSize: 10,
                  fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  // DANA logo (biru dengan teks)
  Widget _danaLogo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF118EEA),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'DANA',
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // QRIS logo (merah dengan simbol QR)
  Widget _qrisLogo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.qr_code_rounded, color: Colors.white, size: 12),
          SizedBox(width: 2),
          Text(
            'QRIS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ── Proses checkout setelah metode bayar dipilih ──────────────────────────
  Future<void> _checkout(PaymentMethod paymentMethod) async {
    if (_cm.items.isEmpty) return;
    final c = AdaptiveColors(context);
    setState(() => _checkoutLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _checkoutLoading = false);

    final totalSebelumClear = _cm.totalPrice;

    final snapshotItems = _cm.items
        .map((ci) => OrderItem(
              name: ci.product.name,
              emoji: ci.product.emoji,
              qty: ci.quantity,
              priceValue: ci.product.priceValue,
            ))
        .toList();

    final auth = AuthService.instance;
    bool orderSaved = false;
    bool rewardsEarned = false;
    int pointsEarned = 0;

    if (auth.isLoggedIn && auth.currentUser != null) {
      final order = OrderModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: auth.currentUser!.id,
        items: snapshotItems,
        totalPrice: totalSebelumClear,
        status: 'selesai',
        createdAt: DateTime.now(),
        paymentMethod: paymentMethod.id, // ← simpan metode bayar
      );
      orderSaved = await auth.saveOrder(order);

      // ── Beri poin & tiket gacha setelah order tersimpan ───────────────
      if (orderSaved) {
        final orderSummary = snapshotItems.length == 1
            ? '${snapshotItems.first.name} x${snapshotItems.first.qty}'
            : '${snapshotItems.first.name} +${snapshotItems.length - 1} lainnya';
        pointsEarned = RewardsService.instance
            .calculatePoints(totalSebelumClear);
        rewardsEarned = await RewardsService.instance.earnFromOrder(
          orderId: order.id,
          totalPriceInThousands: totalSebelumClear,
          orderSummary: orderSummary,
        );
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: c.cardBg,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon sukses
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: paymentMethod.color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text('✅', style: const TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 20),
              Text('Pesanan Dikonfirmasi!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                  )),
              const SizedBox(height: 8),
              Text(
                "Terima kasih! Pesanan rotimu sedang\ndiproses oleh tim D'Mals 🍞",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textMuted, height: 1.5),
              ),
              const SizedBox(height: 12),

              // Info total & metode bayar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total',
                          style: TextStyle(fontSize: 13, color: c.textMuted)),
                      Text('Rp ${totalSebelumClear}k',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.primary,
                          )),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Metode Bayar',
                          style: TextStyle(fontSize: 13, color: c.textMuted)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: paymentMethod.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          paymentMethod.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: paymentMethod.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ]),
              ),

              const SizedBox(height: 8),
              if (auth.isLoggedIn)
                Text(
                  orderSaved
                      ? '✓ Tersimpan di riwayat pesanan'
                      : '⚠ Gagal simpan ke riwayat',
                  style: TextStyle(
                    fontSize: 11,
                    color: orderSaved ? const Color(0xFF2E7D32) : c.errorRed,
                  ),
                ),
              if (auth.isLoggedIn && orderSaved && rewardsEarned) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('🪙', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text('+$pointsEarned poin',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.primary)),
                    const SizedBox(width: 14),
                    const Text('🎫', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 6),
                    Text('+1 tiket gacha',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.primary)),
                  ]),
                ),
              ],
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  _cm.clear();
                  widget.onUpdate?.call();
                  Navigator.pop(context);
                  _goToMain();
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text('Kembali ke Menu',
                        style: TextStyle(
                          color: c.cardBg,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        )),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: Stack(
            children: [
              Column(
                children: [
                  _buildHeader(c),
                  if (_cm.items.isNotEmpty) _buildSummaryBar(),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _cm.items.isEmpty
                        ? _buildEmptyState(c)
                        : _buildCartList(c),
                  ),
                  if (_cm.items.isNotEmpty) const SizedBox(height: 90),
                ],
              ),
              if (_cm.items.isNotEmpty)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCheckoutBar(c),
                      _buildBottomNav(c),
                    ],
                  ),
                )
              else
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _buildBottomNav(c),
                ),
            ],
          ),
        ),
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
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Keranjang',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                  letterSpacing: -0.5)),
          Text('${_cm.totalItems} item',
              style: TextStyle(fontSize: 12, color: c.textMuted)),
        ]),
      ]),
    );
  }

  Widget _buildSummaryBar() {
    final c = AdaptiveColors(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: c.primary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('${_cm.totalItems} item dipilih',
              style: TextStyle(fontSize: 12, color: c.textMuted)),
          Text('Total: Rp ${_cm.totalPrice}k',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
        ],
      ),
    );
  }

  Widget _buildCartList(AdaptiveColors c) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      physics: const BouncingScrollPhysics(),
      itemCount: _cm.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _buildCartCard(_cm.items[i], c),
    );
  }

  Widget _buildCartCard(CartItem item, AdaptiveColors c) {
    return Dismissible(
      key: Key(item.product.name),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: c.errorRed.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_rounded, color: c.errorRed, size: 24),
      ),
      onDismissed: (_) => _removeItem(item),
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: c.primary.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: item.product.bgTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: item.product.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(item.product.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, e, s) => Center(
                              child: Text(item.product.emoji,
                                  style: const TextStyle(fontSize: 26)))),
                    )
                  : Center(
                      child: Text(item.product.emoji,
                          style: const TextStyle(fontSize: 26))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.product.name,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.primary)),
                  const SizedBox(height: 2),
                  Text(item.product.price,
                      style: TextStyle(fontSize: 12, color: c.textMuted)),
                  const SizedBox(height: 2),
                  Text(
                      'Subtotal: Rp ${item.product.priceValue * item.quantity}k',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.primary)),
                ],
              ),
            ),
            _buildStepper(item, c),
          ]),
        ),
      ),
    );
  }

  Widget _buildStepper(CartItem item, AdaptiveColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.isDark ? Colors.white.withOpacity(0.07) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () {
              _cm.decrement(item.product);
              _refresh();
            },
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c.accent.withOpacity(0.4),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(11),
                  bottomLeft: Radius.circular(11),
                ),
              ),
              child: Icon(Icons.remove_rounded, size: 14, color: c.primary),
            ),
          ),
          SizedBox(
            width: 32,
            child: Center(
              child: Text('${item.quantity}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.primary,
                  )),
            ),
          ),
          GestureDetector(
            onTap: () {
              _cm.increment(item.product);
              _refresh();
            },
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(11),
                  bottomRight: Radius.circular(11),
                ),
              ),
              child: Icon(Icons.add_rounded, size: 14, color: c.cardBg),
            ),
          ),
        ],
      ),
    );
  }

  // Tombol checkout → buka sheet pilih pembayaran
  Widget _buildCheckoutBar(AdaptiveColors c) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: GestureDetector(
        onTap: _checkoutLoading ? null : _showPaymentSheet,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 60,
          decoration: BoxDecoration(
            color: _checkoutLoading ? c.primary.withOpacity(0.7) : c.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: c.primary.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_checkoutLoading)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: c.cardBg, strokeWidth: 2),
                )
              else ...[
                Icon(Icons.shopping_cart_checkout_rounded,
                    color: c.cardBg, size: 22),
                const SizedBox(width: 12),
                Text('Checkout  •  Rp ${_cm.totalPrice}k',
                    style: TextStyle(
                      color: c.cardBg,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AdaptiveColors c) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: c.accent.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child:
                const Center(child: Text('🛍', style: TextStyle(fontSize: 42))),
          ),
          const SizedBox(height: 20),
          Text('Keranjang masih kosong',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.primary,
              )),
          const SizedBox(height: 6),
          Text('Tambahkan roti pilihanmu\ndari halaman menu utama',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: c.textMuted, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _goToMain,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text('Pilih Menu',
                  style: TextStyle(
                    color: c.cardBg,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(AdaptiveColors c) {
    final icons = [
      Icons.home_outlined,
      Icons.favorite_border_rounded,
      Icons.shopping_bag_rounded,
    ];
    final badges = [0, WishlistManager.instance.count, 0];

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
              final active = index == 2;
              return GestureDetector(
                onTap: () {
                  if (index == 0) {
                    _goToMain();
                  } else if (index == 1) {
                    _goToWishlist();
                  }
                },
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
