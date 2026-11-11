import 'package:flutter/material.dart';
import 'app_state.dart';
import 'custom_bread_model.dart';
import 'keranjang.dart';
import 'theme_manager.dart';

class CustomBreadPage extends StatefulWidget {
  final VoidCallback? onUpdate;
  const CustomBreadPage({super.key, this.onUpdate});

  @override
  State<CustomBreadPage> createState() => _CustomBreadPageState();
}

class _CustomBreadPageState extends State<CustomBreadPage> {
  int _type = 0;
  int _flavor = 0;
  int _texture = 0;
  int _quantity = 1;
  final Set<int> _toppings = {};

  CustomBread get _bread => CustomBread(
        type: _type,
        toppingIndexes: _toppings,
        flavor: _flavor,
        texture: _texture,
        quantity: _quantity,
      );

  void _addToCart() {
    final bread = _bread;
    final product = bread.toProduct();
    for (var i = 0; i < bread.quantity; i++) {
      CartManager.instance.add(product);
    }
    widget.onUpdate?.call();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${bread.quantity} roti custom ditambahkan ke keranjang'),
      action: SnackBarAction(label: 'Lihat', onPressed: _openCart),
    ));
  }

  void _openCart() {
    Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => KeranjangPage(onUpdate: widget.onUpdate),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final bread = _bread;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Custom Roti'), actions: [
        IconButton(
            onPressed: _openCart,
            tooltip: 'Keranjang',
            icon: const Icon(Icons.shopping_bag_outlined)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          _card(c, [
            Icon(Icons.bakery_dining_rounded, size: 48, color: c.primary),
            const SizedBox(height: 12),
            Text('Racik roti signature-mu',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: c.primary)),
            const SizedBox(height: 8),
            const Text('Pilih kombinasi favoritmu. Deskripsi dan harga akan '
                'diperbarui otomatis setiap kali pilihan berubah.'),
            const SizedBox(height: 8),
            Text('Harga dasar ${rupiah(CustomBread.basePrice)} / roti',
                style:
                    TextStyle(color: c.primary, fontWeight: FontWeight.w600)),
          ]),
          _options(c, '1. Jenis roti', CustomBread.types, _type,
              (i) => setState(() => _type = i)),
          _card(c, [
            _heading('2. Topping'),
            const Text('Boleh pilih lebih dari satu atau tanpa topping.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilterChip(
                  label: const Text('Tanpa topping'),
                  selected: _toppings.isEmpty,
                  onSelected: (_) => setState(_toppings.clear)),
              for (var i = 0; i < CustomBread.toppings.length; i++)
                FilterChip(
                  label: Text('${CustomBread.toppings[i].label}\n'
                      '+${rupiah(CustomBread.toppings[i].price)}'),
                  selected: _toppings.contains(i),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      _toppings.add(i);
                    } else {
                      _toppings.remove(i);
                    }
                  }),
                ),
            ]),
          ]),
          _options(c, '3. Rasa', CustomBread.flavors, _flavor,
              (i) => setState(() => _flavor = i)),
          _options(c, '4. Tekstur', CustomBread.textures, _texture,
              (i) => setState(() => _texture = i)),
          _card(c, [
            _heading('5. Jumlah roti'),
            const Text('1–99 roti dengan kombinasi yang sama.'),
            Row(children: [
              IconButton(
                  tooltip: 'Kurangi jumlah',
                  onPressed:
                      _quantity > 1 ? () => setState(() => _quantity--) : null,
                  icon: const Icon(Icons.remove_circle_outline)),
              Text('$_quantity',
                  key: const Key('custom-quantity'),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              IconButton(
                  tooltip: 'Tambah jumlah',
                  onPressed:
                      _quantity < 99 ? () => setState(() => _quantity++) : null,
                  icon: const Icon(Icons.add_circle_outline)),
            ]),
          ]),
          _card(c, [
            _heading('Kreasi rotimu'),
            Text(bread.description,
                key: const Key('custom-description'),
                style: const TextStyle(height: 1.6)),
            const SizedBox(height: 16),
            _heading('Rincian harga per roti'),
            _priceRow('Roti dasar', CustomBread.basePrice),
            _priceRow(
                CustomBread.types[_type].label, CustomBread.types[_type].price),
            for (final topping in bread.selectedToppings)
              _priceRow('Topping ${topping.label}', topping.price),
            if (_toppings.isEmpty) _priceRow('Tanpa topping', 0),
            _priceRow('Rasa ${CustomBread.flavors[_flavor].label}',
                CustomBread.flavors[_flavor].price),
            _priceRow('Tekstur ${CustomBread.textures[_texture].label}',
                CustomBread.textures[_texture].price),
            const Divider(),
            _priceRow('Harga per roti', bread.unitPrice),
            Text('${rupiah(bread.unitPrice)} × $_quantity roti'),
            const SizedBox(height: 12),
            Text('Total ${rupiah(bread.totalPrice)}',
                key: const Key('custom-total'),
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: c.primary)),
          ]),
          FilledButton.icon(
            key: const Key('add-custom-bread'),
            onPressed: _addToCart,
            icon: const Icon(Icons.add_shopping_cart),
            label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Tambah ke Keranjang')),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );

  Widget _card(AdaptiveColors c, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.border)),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _options(AdaptiveColors c, String title, List<BreadOption> options,
          int selected, ValueChanged<int> onSelected) =>
      _card(c, [
        _heading(title),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < options.length; i++)
            ChoiceChip(
                label:
                    Text('${options[i].label}\n+${rupiah(options[i].price)}'),
                selected: selected == i,
                onSelected: (_) => onSelected(i)),
        ]),
      ]);

  Widget _priceRow(String label, int amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(rupiah(amount),
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      );
}
