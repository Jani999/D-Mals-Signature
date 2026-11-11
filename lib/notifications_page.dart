import 'package:flutter/material.dart';

import 'minigame/minigame_models.dart';
import 'minigame/minigame_repository.dart';
import 'minigame/minigame_widgets.dart';
import 'theme_manager.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _repo = MinigameRepository.instance;
  Inbox? _inbox;
  String? _error;
  final Set<String> _claiming = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final inbox = await _repo.loadInbox();
      if (mounted) setState(() => _inbox = inbox);
    } on MinigameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _claim(PetBox box) async {
    if (_claiming.contains(box.id)) return;
    setState(() => _claiming.add(box.id));
    final res = await showOpenBoxDialog(context,
        boxTier: box.tier, action: () async => [await _repo.claimBox(box.id)]);
    if (!mounted) return;
    setState(() => _claiming.remove(box.id));
    await _load();
    if (res != null && mounted) {
      showBrandSnack(
          context, '${res.first.species.name} bergabung ke koleksimu!');
    }
  }

  Future<void> _markAll() async {
    try {
      await _repo.markRead();
      await _load();
    } on MinigameException catch (e) {
      if (mounted) showBrandSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final inbox = _inbox;
    final hasUnread = inbox?.notifications.any((n) => !n.isRead) ?? false;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Row(children: [
                  BrandIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: 'Kembali',
                      onTap: () => Navigator.pop(context)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notifikasi',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: c.primary,
                                  letterSpacing: -0.5)),
                          Text('Kabar terbaru & kotak harta',
                              style:
                                  TextStyle(fontSize: 12, color: c.textMuted)),
                        ]),
                  ),
                  BrandIconButton(
                      icon: Icons.done_all_rounded,
                      tooltip: 'Tandai semua dibaca',
                      onTap: hasUnread ? _markAll : null),
                ]),
              ),
              Expanded(child: _body(c, inbox)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _body(AdaptiveColors c, Inbox? inbox) {
    if (inbox == null) {
      if (_error == null) {
        return Center(child: CircularProgressIndicator(color: c.primary));
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off_rounded, color: c.textMuted, size: 36),
            const SizedBox(height: 10),
            Text(_error!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textPrimary)),
            const SizedBox(height: 14),
            BrandButton(
                label: 'Coba Lagi', icon: Icons.refresh_rounded, onTap: _load),
          ]),
        ),
      );
    }
    if (inbox.notifications.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
                color: c.accent.withOpacity(0.3), shape: BoxShape.circle),
            child: Icon(Icons.notifications_none_rounded,
                size: 38, color: c.primary),
          ),
          const SizedBox(height: 18),
          Text('Belum ada notifikasi',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: c.primary)),
          const SizedBox(height: 4),
          Text('Belanja minimal Rp50.000 untuk dapat kotak harta!',
              style: TextStyle(fontSize: 12, color: c.textMuted)),
        ]),
      );
    }
    return RefreshIndicator(
      color: c.primary,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: inbox.notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _card(c, inbox.notifications[i], inbox),
      ),
    );
  }

  Widget _card(AdaptiveColors c, AppNotification n, Inbox inbox) {
    final box =
        n.type == 'reward_box' ? inbox.boxes[n.payload['box_id']] : null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: n.isRead
            ? c.cardBg
            : Color.alphaBlend(c.accent.withOpacity(.18), c.cardBg),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: n.isRead ? c.border : c.accent),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (box != null)
          SizedBox(
            width: 72,
            child: TreasureBox(
                tier: box.tier, size: 46, open: box.claimed ? 1 : 0),
          )
        else
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: c.primary.withOpacity(.08),
                borderRadius: BorderRadius.circular(12)),
            child:
                Icon(Icons.notifications_outlined, color: c.primary, size: 20),
          ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (!n.isRead)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 6),
                  decoration:
                      BoxDecoration(color: c.errorRed, shape: BoxShape.circle),
                ),
              Expanded(
                child: Text(n.title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary)),
              ),
            ]),
            const SizedBox(height: 4),
            if (box != null) ...[
              TierBadge(box.tier, compact: true),
              const SizedBox(height: 6),
            ],
            Text(n.body,
                style:
                    TextStyle(fontSize: 12, color: c.textMuted, height: 1.45)),
            const SizedBox(height: 6),
            Text(_time(n.createdAt),
                style: TextStyle(fontSize: 11, color: c.textMuted)),
            if (box != null) ...[
              const SizedBox(height: 10),
              if (box.claimed)
                Row(children: [
                  Icon(Icons.check_circle_rounded,
                      size: 16, color: c.successGreen),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                        box.petId == null
                            ? 'Sudah dibuka'
                            : 'Sudah dibuka · ${PetSpecies.byId(box.petId!).name}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.textPrimary)),
                  ),
                ])
              else
                BrandButton(
                  label: 'Claim',
                  icon: Icons.card_giftcard_rounded,
                  loading: _claiming.contains(box.id),
                  onTap: () => _claim(box),
                ),
            ],
          ]),
        ),
      ]),
    );
  }

  String _time(DateTime dt) {
    final d = DateTime.now().difference(dt.toLocal());
    if (d.inMinutes < 1) return 'Baru saja';
    if (d.inHours < 1) return '${d.inMinutes} menit lalu';
    if (d.inDays < 1) return '${d.inHours} jam lalu';
    if (d.inDays < 7) return '${d.inDays} hari lalu';
    final l = dt.toLocal();
    return '${l.day}/${l.month}/${l.year}';
  }
}
