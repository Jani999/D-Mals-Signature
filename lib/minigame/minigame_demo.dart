import 'package:flutter/material.dart';

import '../notifications_page.dart';
import 'minigame_page.dart';

/// Hanya aktif dengan `--dart-define=MINIGAME_DEMO=true` (data lokal, tanpa
/// login/Supabase) — untuk screenshot & uji tampilan.
/// `?page=notifikasi` membuka halaman Notifikasi; selain itu Minigame.
class MinigameDemoHome extends StatelessWidget {
  const MinigameDemoHome({super.key});

  @override
  Widget build(BuildContext context) {
    final page = Uri.base.queryParameters['page'];
    return page == 'notifikasi'
        ? const NotificationsPage()
        : const MinigamePage();
  }
}
