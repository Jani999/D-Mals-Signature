import 'package:flutter/material.dart';
import 'app_state.dart';

class BreadOption {
  final String label;
  final int price;
  const BreadOption(this.label, this.price);
}

// Harga dalam rupiah. Harga tambahan selain topping adalah harga awal toko.
class CustomBread {
  static const basePrice = 5000;
  static const types = [
    BreadOption('Roti bulat', 0),
    BreadOption('Roti susu', 3000),
    BreadOption('Roti gandum', 4000),
    BreadOption('Brioche', 6000),
  ];
  static const toppings = [
    BreadOption('Coklat', 6000),
    BreadOption('Vanilla', 8000),
    BreadOption('Matcha', 10000),
  ];
  static const flavors = [
    BreadOption('Original', 0),
    BreadOption('Susu', 2000),
    BreadOption('Madu', 3000),
    BreadOption('Keju', 4000),
  ];
  static const textures = [
    BreadOption('Lembut', 0),
    BreadOption('Kenyal', 1000),
    BreadOption('Renyah di luar', 2000),
  ];

  final int type;
  final Set<int> toppingIndexes;
  final int flavor;
  final int texture;
  final int quantity;

  CustomBread({
    this.type = 0,
    Set<int> toppingIndexes = const {},
    this.flavor = 0,
    this.texture = 0,
    this.quantity = 1,
  }) : toppingIndexes = Set.unmodifiable(toppingIndexes) {
    if (type < 0 ||
        type >= types.length ||
        flavor < 0 ||
        flavor >= flavors.length ||
        texture < 0 ||
        texture >= textures.length ||
        toppingIndexes.any((i) => i < 0 || i >= toppings.length) ||
        quantity < 1 ||
        quantity > 99) {
      throw ArgumentError('Pilihan roti atau jumlah tidak valid.');
    }
  }

  List<BreadOption> get selectedToppings => [
        for (var i = 0; i < toppings.length; i++)
          if (toppingIndexes.contains(i)) toppings[i],
      ];
  String get toppingLabel => selectedToppings.isEmpty
      ? 'Tanpa topping'
      : selectedToppings.map((o) => o.label).join(' + ');
  int get unitPrice =>
      basePrice +
      types[type].price +
      selectedToppings.fold<int>(0, (sum, o) => sum + o.price) +
      flavors[flavor].price +
      textures[texture].price;
  int get totalPrice => unitPrice * quantity;
  String get description =>
      '${types[type].label} dengan rasa ${flavors[flavor].label.toLowerCase()} '
      'dan tekstur ${textures[texture].label.toLowerCase()}, '
      '${selectedToppings.isEmpty ? 'tanpa topping' : 'dilengkapi topping $toppingLabel'}. '
      'Dibuat sesuai kombinasi pilihanmu.';

  BreadProduct toProduct() => BreadProduct(
        // Nama memuat semua opsi agar keranjang dan riwayat membedakan resep.
        name: 'Custom ${types[type].label} • $toppingLabel • '
            '${flavors[flavor].label} • ${textures[texture].label}',
        subtitle: toppingLabel,
        description: description,
        price: rupiah(unitPrice),
        // Katalog, checkout, reward, dan riwayat menggunakan ribuan rupiah.
        priceValue: unitPrice ~/ 1000,
        emoji: '🍞',
        bgTint: const Color(0xFFFFF8F0),
        category: 'Custom Roti',
      );
}

String rupiah(int value) => 'Rp ${value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    )}';
