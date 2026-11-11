import 'package:flutter_test/flutter_test.dart';
import 'package:dmals_signature/app_state.dart';
import 'package:dmals_signature/auth_service.dart';
import 'package:dmals_signature/custom_bread_model.dart';

void main() {
  test('Base price and each topping', () {
    expect(CustomBread().unitPrice, 5000);
    for (var i = 0; i < 3; i++) {
      expect(
          CustomBread(toppingIndexes: {i}).unitPrice, [11000, 13000, 15000][i]);
    }
    expect(rupiah(1234000), 'Rp 1.234.000');
  });
  test('All surcharges are multiplied by quantity', () {
    final bread = CustomBread(
        type: 3, toppingIndexes: {0, 1, 2}, flavor: 3, texture: 2, quantity: 3);
    expect(bread.unitPrice, 41000);
    expect(bread.totalPrice, 123000);
    expect(bread.toProduct().priceValue, 41);
    expect(bread.description, contains('Brioche'));
    expect(bread.description, contains('keju'));
    expect(bread.description, contains('renyah di luar'));
  });
  test('Reject invalid quantities and choices', () {
    for (final quantity in [0, -1, 100]) {
      expect(() => CustomBread(quantity: quantity), throwsArgumentError);
    }
    expect(() => CustomBread(type: 4), throwsArgumentError);
    expect(() => CustomBread(toppingIndexes: {3}), throwsArgumentError);
    expect(() => CustomBread(flavor: -1), throwsArgumentError);
    expect(() => CustomBread(texture: 3), throwsArgumentError);
  });
  test('Recipes merge correctly and survive order serialization', () {
    final cart = CartManager.instance;
    cart.clear();
    addTearDown(cart.clear);
    final first = CustomBread(toppingIndexes: {0, 2}).toProduct();
    cart.add(first);
    cart.add(CustomBread(toppingIndexes: {2, 0}).toProduct());
    cart.add(CustomBread(toppingIndexes: {0, 2}, texture: 1).toProduct());
    expect(cart.items.length, 2);
    expect(cart.items.first.quantity, 2);
    expect(cart.totalPrice, 64);
    final order = OrderItem(
        name: first.name,
        emoji: first.emoji,
        priceValue: first.priceValue,
        qty: 2);
    final restored = OrderItem.fromJson(order.toJson());
    expect(restored.name, first.name);
    expect(restored.subtotal, 42);
  });
}
