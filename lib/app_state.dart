import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// MODELS
// ═══════════════════════════════════════════════════════════════════════════════

class BreadProduct {
  final String name;
  final String subtitle;
  final String description;
  final String price;
  final int priceValue;
  final String emoji;
  final Color bgTint;
  final String category;
  final String? imageUrl;

  const BreadProduct({
    required this.name,
    required this.subtitle,
    required this.description,
    required this.price,
    required this.priceValue,
    required this.emoji,
    required this.bgTint,
    required this.category,
    this.imageUrl,
  });
}

class CartItem {
  final BreadProduct product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});
}

// ═══════════════════════════════════════════════════════════════════════════════
// PAYMENT METHOD — daftar metode pembayaran yang tersedia
// ═══════════════════════════════════════════════════════════════════════════════

class PaymentMethod {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  final Color bgColor;
  final String description;

  const PaymentMethod({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.bgColor,
    required this.description,
  });
}

const paymentMethods = <PaymentMethod>[
  PaymentMethod(
    id: 'bca',
    name: 'BCA',
    emoji: '🏦',
    color: Color(0xFF006EAF),
    bgColor: Color(0xFFE3F2FD),
    description: 'Transfer via m-BCA / ATM BCA',
  ),
  PaymentMethod(
    id: 'bri',
    name: 'BRI',
    emoji: '🏦',
    color: Color(0xFF003F87),
    bgColor: Color(0xFFE8EAF6),
    description: 'Transfer via BRImo / ATM BRI',
  ),
  PaymentMethod(
    id: 'gopay',
    name: 'GoPay',
    emoji: '💚',
    color: Color(0xFF00AA5B),
    bgColor: Color(0xFFE8F5E9),
    description: 'Bayar via dompet GoPay',
  ),
  PaymentMethod(
    id: 'dana',
    name: 'DANA',
    emoji: '💙',
    color: Color(0xFF118EEA),
    bgColor: Color(0xFFE3F2FD),
    description: 'Bayar via dompet DANA',
  ),
  PaymentMethod(
    id: 'qris',
    name: 'QRIS',
    emoji: '📱',
    color: Color(0xFFE53935),
    bgColor: Color(0xFFFFEBEB),
    description: 'Scan QR Code dari app manapun',
  ),
];

// ═══════════════════════════════════════════════════════════════════════════════
// THEME COLORS
// ═══════════════════════════════════════════════════════════════════════════════

class AppColors {
  static const creamyWhite = Color(0xFFFDF6EC);
  static const deepChocolate = Color(0xFF3E2723);
  static const softLatte = Color(0xFFD7CCC8);
  static const solidBlack = Color(0xFF1A1A1A);
  static const cardBg = Color(0xFFFFFFFF);
  static const mutedText = Color(0xFF9E9E9E);
  static const errorRed = Color(0xFFE53935);
  static const errorRedLight = Color(0xFFFFEBEB);
}

// ═══════════════════════════════════════════════════════════════════════════════
// CATEGORY COLORS
// ═══════════════════════════════════════════════════════════════════════════════

class CategoryColors {
  static const manisA = Color(0xFF7B3F00);
  static const manisBg = Color(0xFFFFF8F0);
  static const manisBg2 = Color(0xFFFFEDD5);

  static const dagingA = Color(0xFF7A1A00);
  static const dagingBg = Color(0xFFFFF4F2);
  static const dagingBg2 = Color(0xFFFFE5DF);

  static const eropaA = Color(0xFF5C4A1E);
  static const eropaBg = Color(0xFFFFFBF0);
  static const eropaBg2 = Color(0xFFF5EAC8);
}

// ═══════════════════════════════════════════════════════════════════════════════
// ALL BREAD PRODUCTS
// ═══════════════════════════════════════════════════════════════════════════════

const allProducts = <BreadProduct>[
  // ── POJOK MANIS ─────────────────────────────────────────────────────────────
  BreadProduct(
    name: 'Choco Lava Bun',
    subtitle: 'Cokelat lumer melimpah di dalam',
    description:
        'Roti empuk dengan isian cokelat lumer yang melimpah. Setiap gigitan menghadirkan sensasi cokelat hangat yang mengalir lembut, dibuat dari dark chocolate pilihan dengan tekstur roti yang fluffy dan ringan.',
    price: 'Rp 22k',
    priceValue: 22,
    emoji: '🍫',
    bgTint: CategoryColors.manisBg,
    category: 'Pojok Manis',
    imageUrl: 'assets/image/POJOK MANIS/Choco Lava Bun.png',
  ),
  BreadProduct(
    name: 'Milk Cheese Pillow',
    subtitle: 'Lembut susu, gurih keju parut',
    description:
        'Roti susu lembut dengan taburan keju parut yang gurih. Dibuat dari adonan susu segar yang menghasilkan tekstur seperti bantal, kemudian ditaburi keju cheddar parut yang meleleh sempurna saat dipanggang.',
    price: 'Rp 20k',
    priceValue: 20,
    emoji: '🧀',
    bgTint: CategoryColors.manisBg2,
    category: 'Pojok Manis',
    imageUrl: 'assets/image/POJOK MANIS/Milk Cheese Pillow.png',
  ),
  BreadProduct(
    name: 'Sweet Corn Delight',
    subtitle: 'Jagung manis & krim spesial',
    description:
        'Roti dengan topping jagung manis dan krim spesial. Perpaduan jagung segar yang manis dengan krim keju spesial buatan kami yang creamy, menghadirkan cita rasa unik yang sulit dilupakan.',
    price: 'Rp 19k',
    priceValue: 19,
    emoji: '🌽',
    bgTint: CategoryColors.manisBg,
    category: 'Pojok Manis',
    imageUrl: 'assets/image/POJOK MANIS/Sweet Corn Delight.png',
  ),
  BreadProduct(
    name: 'Classic Raisin Roll',
    subtitle: 'Kismis premium di setiap lapisan',
    description:
        'Roti gulung dengan kismis premium di setiap lapisan. Dibuat dengan teknik gulung tradisional yang memastikan kismis sultana tersebar merata di seluruh lapisan roti, memberikan rasa manis alami yang khas.',
    price: 'Rp 18k',
    priceValue: 18,
    emoji: '🍇',
    bgTint: CategoryColors.manisBg2,
    category: 'Pojok Manis',
    imageUrl: 'assets/image/POJOK MANIS/Classic Raisin Roll.png',
  ),
  BreadProduct(
    name: 'Vanilla Custard Crown',
    subtitle: 'Vla vanilla lembut dalam mahkota',
    description:
        'Roti bentuk mahkota dengan isian vla vanilla yang lembut. Adonan roti dibentuk menyerupai mahkota kerajaan yang cantik, dengan isian custard vanilla homemade yang creamy dan harum di setiap sudutnya.',
    price: 'Rp 24k',
    priceValue: 24,
    emoji: '👑',
    bgTint: CategoryColors.manisBg,
    category: 'Pojok Manis',
    imageUrl: 'assets/image/POJOK MANIS/Vanilla Custard Crown.png',
  ),

  // ── POJOK DAGING ────────────────────────────────────────────────────────────
  BreadProduct(
    name: 'Smoked Beef & Cheese',
    subtitle: 'Daging asap & keju lembaran premium',
    description:
        'Roti dengan irisan daging asap dan keju lembaran. Daging sapi asap premium yang tipis dan gurih dipadukan dengan keju cheddar lembaran yang meleleh sempurna, diapit roti empuk yang dipanggang hingga kecokelatan.',
    price: 'Rp 28k',
    priceValue: 28,
    emoji: '🥩',
    bgTint: CategoryColors.dagingBg,
    category: 'Pojok Daging',
    imageUrl: 'assets/image/POJOK DAGING/Smoked Beef & Cheese.png',
  ),
  BreadProduct(
    name: 'Chicken Floss Original',
    subtitle: 'Abon ayam original menutupi seluruh roti',
    description:
        'Roti abon ayam original yang menutupi seluruh permukaan roti. Abon ayam buatan sendiri yang halus dan gurih membalut seluruh permukaan roti yang lembut, dengan sedikit olesan margarin untuk cita rasa yang lebih kaya.',
    price: 'Rp 22k',
    priceValue: 22,
    emoji: '🐔',
    bgTint: CategoryColors.dagingBg2,
    category: 'Pojok Daging',
    imageUrl: 'assets/image/POJOK DAGING/Chicken Floss Original.png',
  ),
  BreadProduct(
    name: 'Spicy Flossy Bun',
    subtitle: 'Abon pedas & olesan mayones',
    description:
        'Roti dengan abon ayam pedas dan sedikit olesan mayones. Abon ayam yang telah dibumbui cabai rawit pilihan menghadirkan sensasi pedas yang menggugah selera, diimbangi dengan creamy mayones Jepang di atasnya.',
    price: 'Rp 23k',
    priceValue: 23,
    emoji: '🌶️',
    bgTint: CategoryColors.dagingBg,
    category: 'Pojok Daging',
    imageUrl: 'assets/image/POJOK DAGING/Spicy Flossy Bun.png',
  ),
  BreadProduct(
    name: 'Sausage Frank Roll',
    subtitle: 'Sosis sapi jumbo, saus tomat & mustard',
    description:
        'Roti yang melilit sosis sapi jumbo dengan saus tomat dan mustard. Sosis sapi premium ukuran jumbo dililitkan erat dengan adonan roti, lalu dipanggang hingga sempurna dan disajikan dengan saus tomat segar serta mustard kuning klasik.',
    price: 'Rp 25k',
    priceValue: 25,
    emoji: '🌭',
    bgTint: CategoryColors.dagingBg2,
    category: 'Pojok Daging',
    imageUrl: 'assets/image/POJOK DAGING/Sausage Frank Roll.png',
  ),
  BreadProduct(
    name: 'Garlic Cheese Bread',
    subtitle: 'Mentega bawang putih & mozzarella lebur',
    description:
        'Roti bulat dengan siraman mentega bawang putih dan keju mozarella. Campuran mentega premium dengan bawang putih cincang harum disiramkan merata di atas roti, kemudian ditaburi mozzarella yang meleleh dan berwarna keemasan setelah dipanggang.',
    price: 'Rp 26k',
    priceValue: 26,
    emoji: '🧄',
    bgTint: CategoryColors.dagingBg,
    category: 'Pojok Daging',
    imageUrl: 'assets/image/POJOK DAGING/Garlic Cheese Bread.png',
  ),

  // ── POJOK EROPA ─────────────────────────────────────────────────────────────
  BreadProduct(
    name: 'Butter Croissant',
    subtitle: 'Croissant klasik, aroma mentega kuat',
    description:
        'Croissant klasik dengan aroma mentega yang sangat kuat. Dibuat dengan teknik lamination tradisional Perancis menggunakan 81 lapisan adonan dan mentega berkualitas tinggi, menghasilkan tekstur renyah di luar dan lembut berlapis di dalam.',
    price: 'Rp 28k',
    priceValue: 28,
    emoji: '🥐',
    bgTint: CategoryColors.eropaBg,
    category: 'Pojok Eropa',
  ),
  BreadProduct(
    name: 'Pain Au Chocolat',
    subtitle: 'Pastry berlapis dua batang cokelat',
    description:
        'Pastry berlapis dengan dua batang cokelat di tengahnya. Adonan croissant yang dilipat dengan sempurna membungkus dua batang cokelat dark premium di dalamnya, menghasilkan perpaduan pastry renyah dan cokelat meleleh yang memukau.',
    price: 'Rp 30k',
    priceValue: 30,
    emoji: '🍫',
    bgTint: CategoryColors.eropaBg2,
    category: 'Pojok Eropa',
  ),
  BreadProduct(
    name: 'Cheese John',
    subtitle: 'Long bread, krim mentega & keju melimpah',
    description:
        'Roti panjang (long bread) dengan krim mentega dan taburan keju melimpah. Roti memanjang yang dipotong di tengah, diisi dengan krim mentega yang lembut, kemudian ditaburi campuran keju parmesan dan cheddar yang berlimpah hingga meleleh keemasan.',
    price: 'Rp 27k',
    priceValue: 27,
    emoji: '🫓',
    bgTint: CategoryColors.eropaBg,
    category: 'Pojok Eropa',
  ),
  BreadProduct(
    name: 'Almond Danish',
    subtitle: 'Pastry renyah, almond & glaze manis',
    description:
        'Pastry renyah dengan topping irisan kacang almond dan glaze manis. Adonan danish yang kaya mentega dipanggang hingga berlapis-lapis renyah, kemudian dihiasi irisan kacang almond panggang dan disiram glaze gula yang kilap dan manis.',
    price: 'Rp 32k',
    priceValue: 32,
    emoji: '🌰',
    bgTint: CategoryColors.eropaBg2,
    category: 'Pojok Eropa',
  ),
  BreadProduct(
    name: 'Apple Turnover',
    subtitle: 'Pastry lipat isian selai apel & kayu manis',
    description:
        'Pastry lipat dengan isian selai apel segar dan kayu manis. Lembaran pastry tipis dilipat membungkus isian selai apel Granny Smith yang segar dengan sentuhan kayu manis Ceylon yang harum, menghasilkan sajian pastry hangat yang memikat selera.',
    price: 'Rp 29k',
    priceValue: 29,
    emoji: '🍎',
    bgTint: CategoryColors.eropaBg,
    category: 'Pojok Eropa',
  ),
];

// ═══════════════════════════════════════════════════════════════════════════════
// CATEGORY INFO
// ═══════════════════════════════════════════════════════════════════════════════

class CategoryInfo {
  final String name;
  final Color color;
  final String emoji;
  final String tagline;

  const CategoryInfo({
    required this.name,
    required this.color,
    required this.emoji,
    required this.tagline,
  });
}

const categories = <CategoryInfo>[
  CategoryInfo(
      name: 'Pojok Manis',
      color: CategoryColors.manisA,
      emoji: '🍬',
      tagline: 'Manis di Setiap Gigitan'),
  CategoryInfo(
      name: 'Pojok Daging',
      color: CategoryColors.dagingA,
      emoji: '🥓',
      tagline: 'Gurih & Mengenyangkan'),
  CategoryInfo(
      name: 'Pojok Eropa',
      color: CategoryColors.eropaA,
      emoji: '🥐',
      tagline: 'Cita Rasa Eropa Terbaik'),
];

// ═══════════════════════════════════════════════════════════════════════════════
// WISHLIST MANAGER
// ═══════════════════════════════════════════════════════════════════════════════

class WishlistManager {
  WishlistManager._();
  static final instance = WishlistManager._();

  final List<BreadProduct> _items = [];
  List<BreadProduct> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool contains(BreadProduct p) => _items.any((x) => x.name == p.name);

  bool toggle(BreadProduct p) {
    if (contains(p)) {
      _items.removeWhere((x) => x.name == p.name);
      return false;
    } else {
      _items.add(p);
      return true;
    }
  }

  void remove(BreadProduct p) => _items.removeWhere((x) => x.name == p.name);
  int get totalPrice => _items.fold(0, (sum, p) => sum + p.priceValue);
}

// ═══════════════════════════════════════════════════════════════════════════════
// CART MANAGER
// ═══════════════════════════════════════════════════════════════════════════════

class CartManager {
  CartManager._();
  static final instance = CartManager._();

  final List<CartItem> _items = [];
  List<CartItem> get items => List.unmodifiable(_items);
  int get totalItems => _items.fold(0, (sum, i) => sum + i.quantity);
  int get totalPrice =>
      _items.fold(0, (sum, i) => sum + i.product.priceValue * i.quantity);
  bool contains(BreadProduct p) => _items.any((i) => i.product.name == p.name);

  CartItem? _find(BreadProduct p) {
    try {
      return _items.firstWhere((i) => i.product.name == p.name);
    } catch (_) {
      return null;
    }
  }

  void add(BreadProduct p) {
    final e = _find(p);
    if (e != null)
      e.quantity++;
    else
      _items.add(CartItem(product: p));
  }

  void increment(BreadProduct p) => _find(p)?.quantity++;

  void decrement(BreadProduct p) {
    final item = _find(p);
    if (item == null) return;
    if (item.quantity <= 1)
      _items.removeWhere((i) => i.product.name == p.name);
    else
      item.quantity--;
  }

  void remove(BreadProduct p) =>
      _items.removeWhere((i) => i.product.name == p.name);
  void clear() => _items.clear();
  int quantityOf(BreadProduct p) => _find(p)?.quantity ?? 0;
}
