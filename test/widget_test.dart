import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dmals_signature/app_state.dart';
import 'package:dmals_signature/custom_bread.dart';
import 'package:dmals_signature/theme_manager.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('Custom price and cart (dark=$dark)', (tester) async {
      CartManager.instance.clear();
      addTearDown(CartManager.instance.clear);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var updates = 0;
      await tester.pumpWidget(MaterialApp(
        theme: dark ? ThemeManager.darkTheme : ThemeManager.lightTheme,
        home: CustomBreadPage(onUpdate: () => updates++),
      ));
      final topping = find.text('Coklat\n+Rp 6.000');
      await tester.scrollUntilVisible(topping, 200);
      await tester.pumpAndSettle();
      await tester.ensureVisible(topping);
      await tester.pumpAndSettle();
      await tester.tap(topping);
      await tester.pumpAndSettle();
      final increase = find.byTooltip('Tambah jumlah');
      await tester.scrollUntilVisible(increase, 200);
      await tester.pumpAndSettle();
      await tester.ensureVisible(increase);
      await tester.pumpAndSettle();
      await tester.tap(increase);
      await tester.pumpAndSettle();
      final add = find.byKey(const Key('add-custom-bread'));
      await tester.scrollUntilVisible(add, 200);
      await tester.pumpAndSettle();
      expect(find.text('Total Rp 22.000'), findsOneWidget);
      expect(find.textContaining('dilengkapi topping Coklat'), findsOneWidget);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(CartManager.instance.totalItems, 2);
      expect(CartManager.instance.totalPrice, 22);
      expect(
          CartManager.instance.items.single.product.name, contains('Coklat'));
      expect(updates, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
