import 'package:dmals_signature/minigame/minigame_page.dart';
import 'package:dmals_signature/minigame/minigame_repository.dart';
import 'package:dmals_signature/notifications_page.dart';
import 'package:dmals_signature/theme_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final dark in [false, true]) {
    for (final size in [const Size(390, 844), const Size(1366, 860)]) {
      testWidgets('Minigame & sheet tanpa overflow (dark=$dark, $size)',
          (tester) async {
        MinigameRepository.instance = LocalMinigameRepository.demo();
        final semantics = tester.ensureSemantics();
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: dark ? ThemeManager.darkTheme : ThemeManager.lightTheme,
          home: const MinigamePage(),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Klaim Semua'), findsOneWidget);
        expect(find.text('Brionaga'), findsOneWidget);

        for (final label in ['Kelola', 'Katalog']) {
          await tester.tap(find.bySemanticsLabel(RegExp('^$label')));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byTooltip('Tutup'), findsOneWidget);
          await tester.tap(find.byTooltip('Tutup'));
          await tester.pump(const Duration(milliseconds: 600));
        }

        await tester.tap(find.bySemanticsLabel('Gacha'));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Gacha Pet'), findsOneWidget);
        await tester.tap(find.text('Kembali'));
        await tester.pump(const Duration(milliseconds: 600));

        await tester.tap(find.bySemanticsLabel(RegExp('^Klaim Semua')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('poin masuk ke saldomu'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        semantics.dispose();
      });
    }
  }

  testWidgets('Notifikasi: claim kotak → reveal → sudah dibuka',
      (tester) async {
    MinigameRepository.instance = LocalMinigameRepository.demo();
    final semantics = tester.ensureSemantics();
    // Tinggi ekstra: font uji (Ahem) jauh lebih lebar dari font asli.
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeManager.lightTheme,
      home: const NotificationsPage(),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Claim'), findsWidgets);
    expect(MinigameRepository.instance.unread.value, 3);

    await tester.tap(find.bySemanticsLabel('Claim').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Pet baru didapat!'), findsOneWidget);
    await tester.tap(find.text('Oke, Mantap!'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Sudah dibuka'), findsOneWidget);
    expect(MinigameRepository.instance.unread.value, 2);

    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });
}
