import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_state.dart';
import 'auth_service.dart';
import 'theme_manager.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  List<OrderModel> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final orders = await AuthService.instance.getMyOrders();
    setState(() {
      _orders = orders;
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
          _buildHeader(c),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: c.primary))
                : _orders.isEmpty
                    ? _buildEmpty(c)
                    : _buildList(c),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    return Padding(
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
          Text('Riwayat Pesanan',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: c.primary,
                  letterSpacing: -0.5)),
          Text('${_orders.length} transaksi',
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
            child: Icon(Icons.refresh_rounded, size: 18, color: c.primary),
          ),
        ),
      ]),
    );
  }

  Widget _buildEmpty(AdaptiveColors c) {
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
              const Center(child: Text('🧾', style: TextStyle(fontSize: 40))),
        ),
        const SizedBox(height: 20),
        Text('Belum ada pesanan',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: c.primary)),
        const SizedBox(height: 6),
        Text("Yuk pesan roti D'Mals favoritmu!",
            style: TextStyle(fontSize: 13, color: c.textMuted)),
        const SizedBox(height: 28),
        GestureDetector(
          onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              color: c.primary,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text('Pesan Sekarang',
                style: TextStyle(
                    color: c.cardBg,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
        ),
      ]),
    );
  }

  Widget _buildList(AdaptiveColors c) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: _orders.length,
      separatorBuilder: (ctx, i) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _buildCard(_orders[i], c),
    );
  }

  Widget _buildCard(OrderModel order, AdaptiveColors c) {
    // Cari data payment method untuk warna badge
    final pm = paymentMethods.firstWhere(
      (p) => p.id == order.paymentMethod,
      orElse: () => paymentMethods.last,
    );

    return GestureDetector(
      onTap: () => _showInvoice(order, c),
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: c.primary.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(order.items.first.emoji,
                      style: const TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.items.length == 1
                          ? order.items.first.name
                          : '${order.items.first.name} +${order.items.length - 1} lainnya',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text('${order.totalItems} item',
                        style: TextStyle(fontSize: 11, color: c.textMuted)),
                  ],
                ),
              ),
              _statusBadge(order.status),
            ]),
            const SizedBox(height: 12),
            Divider(color: c.border, height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    '${_formatDate(order.createdAt)}, ${_formatTime(order.createdAt)}',
                    style: TextStyle(fontSize: 11, color: c.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text('Rp ${order.totalPrice}k',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.primary)),
                ]),
                Row(children: [
                  // Badge metode bayar
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: pm.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      pm.name,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: pm.color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Lihat Invoice',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.primary)),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 18, color: c.primary),
                ]),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  // ── INVOICE ───────────────────────────────────────────────────────────────
  void _showInvoice(OrderModel order, AdaptiveColors c) {
    final user = AuthService.instance.currentUser;
    final namaLengkap = (user?.fullName != null && user!.fullName.isNotEmpty)
        ? user.fullName
        : user?.username ?? '-';
    final username = user?.username ?? '-';

    // Data payment method untuk warna & label
    final pm = paymentMethods.firstWhere(
      (p) => p.id == order.paymentMethod,
      orElse: () => paymentMethods.last,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        expand: false,
        builder: (ctx, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            controller: scrollCtrl,
            child: Column(children: [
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

              // Status icon + total
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: order.status == 'selesai'
                          ? const Color(0xFFE8F5E9)
                          : order.status == 'diproses'
                              ? const Color(0xFFFFF8E1)
                              : c.errorRedLight,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        order.status == 'selesai'
                            ? Icons.check_circle_rounded
                            : order.status == 'diproses'
                                ? Icons.access_time_rounded
                                : Icons.cancel_rounded,
                        size: 32,
                        color: order.status == 'selesai'
                            ? const Color(0xFF2E7D32)
                            : order.status == 'diproses'
                                ? const Color(0xFFF57F17)
                                : c.errorRed,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    order.status == 'selesai'
                        ? 'Pesanan Selesai'
                        : order.status == 'diproses'
                            ? 'Sedang Diproses'
                            : 'Dibatalkan',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.primary),
                  ),
                  const SizedBox(height: 4),
                  Text('Rp ${order.totalPrice}k',
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: c.primary)),
                ]),
              ),

              // Info transaksi
              Container(
                margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.border),
                ),
                child: Column(children: [
                  _invoiceRow(
                    label: 'ID Transaksi',
                    value:
                        '#${order.id.substring(order.id.length > 8 ? order.id.length - 8 : 0)}',
                    c: c,
                    canCopy: true,
                    fullValue: order.id,
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Nama Pengguna',
                    value: namaLengkap,
                    c: c,
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Akun',
                    value: '@$username',
                    c: c,
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Tanggal',
                    value: _formatDate(order.createdAt),
                    c: c,
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Waktu',
                    value: _formatTime(order.createdAt),
                    c: c,
                  ),
                  _invoiceDivider(c),

                  // ── METODE PEMBAYARAN ─────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Metode Bayar',
                            style: TextStyle(fontSize: 13, color: c.textMuted)),
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: pm.color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: pm.color.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _paymentIcon(pm.id),
                                  size: 13,
                                  color: pm.color,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  pm.name,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: pm.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Status',
                    value: order.status[0].toUpperCase() +
                        order.status.substring(1),
                    c: c,
                    valueColor: order.status == 'selesai'
                        ? const Color(0xFF2E7D32)
                        : order.status == 'diproses'
                            ? const Color(0xFFF57F17)
                            : c.errorRed,
                  ),
                  _invoiceDivider(c),

                  _invoiceRow(
                    label: 'Total Item',
                    value: '${order.totalItems} item',
                    c: c,
                  ),
                ]),
              ),

              // Detail item pesanan
              Container(
                margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.border),
                ),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Row(children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 16, color: c.textMuted),
                      const SizedBox(width: 8),
                      Text('Detail Pesanan',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: c.primary)),
                    ]),
                  ),
                  Divider(color: c.border, height: 1),
                  ...order.items.map((item) => _buildItemRow(item, c)),
                  Divider(color: c.border, height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Pembayaran',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: c.primary)),
                        Text('Rp ${order.totalPrice}k',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: c.primary)),
                      ],
                    ),
                  ),
                ]),
              ),

              // Tombol tutup
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: GestureDetector(
                  onTap: () => Navigator.pop(sheetCtx),
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text('Tutup',
                          style: TextStyle(
                              color: c.cardBg,
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // Icon per metode bayar
  IconData _paymentIcon(String id) {
    switch (id) {
      case 'bca':
      case 'bri':
        return Icons.account_balance_rounded;
      case 'gopay':
      case 'dana':
        return Icons.account_balance_wallet_rounded;
      case 'qris':
        return Icons.qr_code_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  Widget _buildItemRow(OrderItem item, AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Text(item.emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary)),
            Text('${item.qty}x @ Rp ${item.priceValue}k',
                style: TextStyle(fontSize: 11, color: c.textMuted)),
          ]),
        ),
        Text('Rp ${item.subtotal}k',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.primary)),
      ]),
    );
  }

  Widget _invoiceRow({
    required String label,
    required String value,
    required AdaptiveColors c,
    bool canCopy = false,
    String? fullValue,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: c.textMuted)),
          Row(children: [
            Text(value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? c.textPrimary,
                )),
            if (canCopy) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: fullValue ?? value));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: c.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    duration: const Duration(seconds: 1),
                    content: const Text('ID disalin!',
                        style: TextStyle(color: Colors.white, fontSize: 13)),
                  ));
                },
                child: Icon(Icons.copy_rounded, size: 14, color: c.textMuted),
              ),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _invoiceDivider(AdaptiveColors c) =>
      Divider(color: c.border, height: 1, indent: 16, endIndent: 16);

  Widget _statusBadge(String status) {
    Color bg, text;
    String label;
    IconData icon;
    switch (status) {
      case 'selesai':
        bg = const Color(0xFFE8F5E9);
        text = const Color(0xFF2E7D32);
        label = 'Selesai';
        icon = Icons.check_circle_outline_rounded;
        break;
      case 'diproses':
        bg = const Color(0xFFFFF8E1);
        text = const Color(0xFFF57F17);
        label = 'Diproses';
        icon = Icons.access_time_rounded;
        break;
      default:
        bg = const Color(0xFFFFEBEB);
        text = const Color(0xFFE53935);
        label = 'Batal';
        icon = Icons.cancel_outlined;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: text),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: text)),
      ]),
    );
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m WIB';
  }
}
