import 'package:flutter/material.dart';

import '../rewards_service.dart';
import '../theme_manager.dart';
import 'minigame_config.dart';
import 'minigame_models.dart';
import 'minigame_page.dart' show formatPoints;
import 'minigame_repository.dart';
import 'minigame_widgets.dart';
import 'pet_catalog.g.dart';

Future<void> _showSheet(BuildContext context, Widget child) {
  final c = AdaptiveColors(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.background,
    constraints: const BoxConstraints(maxWidth: 560),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => FractionallySizedBox(heightFactor: .88, child: child),
  );
}

class _SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _SheetHeader(this.title, {this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 8),
      child: Column(children: [
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
              color: c.border, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: c.primary,
                      letterSpacing: -0.5)),
              if (subtitle != null)
                Text(subtitle!,
                    style: TextStyle(fontSize: 12, color: c.textMuted)),
            ]),
          ),
          BrandIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Tutup',
              onTap: () => Navigator.pop(context)),
        ]),
      ]),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String count;
  final Color accent;
  const _SectionHeader(this.title, this.count, this.accent);

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
                color: accent, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: c.primary)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
              color: c.accent.withOpacity(.4),
              borderRadius: BorderRadius.circular(10)),
          child: Text(count,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800, color: c.primary)),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// KELOLA
// ═══════════════════════════════════════════════════════════════════════════════
Future<void> showKelolaSheet(BuildContext context, MinigameRepository repo) =>
    _showSheet(context, _KelolaSheet(repo));

class _KelolaSheet extends StatefulWidget {
  final MinigameRepository repo;
  const _KelolaSheet(this.repo);

  @override
  State<_KelolaSheet> createState() => _KelolaSheetState();
}

class _KelolaSheetState extends State<_KelolaSheet> {
  MinigameState? _state;
  String? _error;
  String? _busy; // id pet yang sedang diproses, atau 'best'

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final st = await widget.repo.loadState();
      if (mounted) setState(() => (_state = st, _error = null));
    } on MinigameException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _run(String key, Future<String?> Function() action) async {
    if (_busy != null) return;
    setState(() => _busy = key);
    try {
      final msg = await action();
      await _load();
      if (mounted && msg != null) showBrandSnack(context, msg);
    } on MinigameException catch (e) {
      if (mounted) showBrandSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final st = _state;
    return Column(children: [
      const _SheetHeader('Kelola Pet'),
      Expanded(
        child: st == null
            ? Center(
                child: _error == null
                    ? CircularProgressIndicator(color: c.primary)
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.textPrimary)),
                          const SizedBox(height: 12),
                          BrandButton(label: 'Coba Lagi', onTap: _load),
                        ]),
                      ))
            : _content(c, st),
      ),
    ]);
  }

  Widget _content(AdaptiveColors c, MinigameState st) {
    final full = st.active.length >= st.slots;
    final storage = List.of(st.storage)
      ..sort((a, b) => b.species.tier.index.compareTo(a.species.tier.index));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        BrandButton(
          label: 'Pasang Terbaik',
          icon: Icons.bolt_rounded,
          expand: true,
          loading: _busy == 'best',
          onTap: full || storage.isEmpty
              ? null
              : () => _run('best', () async {
                    final n = await widget.repo.equipBest();
                    return n == 0
                        ? 'Tidak ada pet yang bisa dipasang'
                        : '$n pet dipasang di lahan';
                  }),
        ),
        const SizedBox(height: 6),
        Text('Otomatis memasang pet tier tertinggi sampai slot penuh.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: c.textMuted)),
        const SizedBox(height: 16),
        _SectionHeader(
            'Pet Aktif', '${st.active.length}/${st.slots}', c.tierCommon),
        const SizedBox(height: 10),
        if (st.active.isEmpty)
          _empty(c, 'Belum ada pet di lahan. Pasang dari Penyimpanan, ya.'),
        for (final p in st.active)
          _row(c, p,
              actionLabel: 'Simpan',
              actionIcon: Icons.inventory_2_outlined,
              onAction: () => _run(p.id, () async {
                    await widget.repo.setActive(p.id, false);
                    return '${p.species.name} disimpan';
                  })),
        if (st.active.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
                'Menyimpan pet akan menghentikan siklusnya. Hasil yang sudah siap otomatis diklaim.',
                style:
                    TextStyle(fontSize: 11, color: c.textMuted, height: 1.4)),
          ),
        const SizedBox(height: 14),
        _SectionHeader('Penyimpanan', '${storage.length}', c.tierLegendB),
        const SizedBox(height: 10),
        if (storage.isEmpty)
          _empty(c,
              'Penyimpanan kosong. Dapatkan pet dari kotak harta atau Gacha.'),
        for (final p in storage)
          _row(c, p,
              actionLabel: 'Pasang',
              actionIcon: Icons.add_rounded,
              onAction: full
                  ? null
                  : () => _run(p.id, () async {
                        await widget.repo.setActive(p.id, true);
                        return '${p.species.name} dipasang di lahan';
                      })),
        if (storage.isNotEmpty && full)
          Text(
              'Slot lahan penuh. Simpan satu pet aktif untuk memasang yang lain.',
              style: TextStyle(fontSize: 11, color: c.textMuted)),
      ],
    );
  }

  Widget _empty(AdaptiveColors c, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(text, style: TextStyle(fontSize: 12, color: c.textMuted)),
      );

  Widget _row(AdaptiveColors c, OwnedPet p,
      {required String actionLabel,
      required IconData actionIcon,
      VoidCallback? onAction}) {
    final tier = p.species.tier;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: tierColor(c, tier)),
          Expanded(
              child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Row(children: [
              PetImage(p.species, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.species.name,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary)),
                      const SizedBox(height: 4),
                      TierBadge(tier, compact: true),
                      const SizedBox(height: 4),
                      Text(tier.rangeLabel,
                          style: TextStyle(fontSize: 11, color: c.textMuted)),
                    ]),
              ),
              BrandButton(
                label: actionLabel,
                icon: actionIcon,
                outlined: true,
                loading: _busy == p.id,
                onTap: _busy == null ? onAction : null,
              ),
            ]),
          )),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// KATALOG
// ═══════════════════════════════════════════════════════════════════════════════
Future<void> showKatalogSheet(BuildContext context, MinigameState state) =>
    _showSheet(context, _KatalogSheet(state));

class _KatalogSheet extends StatelessWidget {
  final MinigameState state;
  const _KatalogSheet(this.state);

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final owned = <int, int>{};
    for (final p in state.pets) {
      owned[p.species.id] = (owned[p.species.id] ?? 0) + 1;
    }
    final pets = List.of(kPetCatalog)
      ..sort((a, b) {
        final t = a.tier.index.compareTo(b.tier.index);
        return t != 0 ? t : a.id.compareTo(b.id);
      });
    return Column(children: [
      _SheetHeader('Katalog Pet',
          subtitle: 'Terkumpul ${owned.length} / ${kPetCatalog.length}'),
      Expanded(
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 104,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) => _KatalogCard(pets[i], owned[pets[i].id] ?? 0),
                childCount: pets.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.border),
              ),
              child: Column(children: [
                const Text('🥐', style: TextStyle(fontSize: 26)),
                const SizedBox(height: 6),
                Text('Pet baru akan hadir di update berikutnya',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.primary)),
                const SizedBox(height: 4),
                Text(
                    'Terus kumpulkan kotak harta dari setiap belanja di D\'mals Signature.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: c.textMuted, height: 1.5)),
              ]),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _KatalogCard extends StatelessWidget {
  final PetSpecies sp;
  final int count;
  const _KatalogCard(this.sp, this.count);

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final has = count > 0;
    return Semantics(
      label: has
          ? '${sp.name}, ${sp.tier.label}, dimiliki $count'
          : 'Pet ${sp.tier.label} belum dimiliki',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: has ? tierColor(c, sp.tier).withOpacity(.5) : c.border),
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: c.background, borderRadius: BorderRadius.circular(14)),
            child: Center(child: PetImage(sp, size: 46, owned: has)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(has ? sp.name : '???',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: has ? c.textPrimary : c.textMuted)),
                    ),
                    if (count > 1)
                      Text('x$count',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: c.primary)),
                  ]),
                  const SizedBox(height: 4),
                  TierBadge(sp.tier, compact: true),
                  const SizedBox(height: 4),
                  Text('${sp.tier.rule.min} - ${sp.tier.rule.max} /3 jam',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: c.textMuted)),
                ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GACHA
// ═══════════════════════════════════════════════════════════════════════════════
Future<void> showGachaDialog(BuildContext context, MinigameRepository repo) =>
    showDialog<void>(context: context, builder: (_) => _GachaDialog(repo));

class _GachaDialog extends StatefulWidget {
  final MinigameRepository repo;
  const _GachaDialog(this.repo);

  @override
  State<_GachaDialog> createState() => _GachaDialogState();
}

class _GachaDialogState extends State<_GachaDialog> {
  bool _busy = false;
  int? _pity;

  @override
  void initState() {
    super.initState();
    widget.repo.loadState().then((st) {
      if (mounted) setState(() => _pity = st.pullsSinceLegend);
    }).catchError((_) {});
  }

  Future<void> _pull(int count) async {
    if (_busy) return;
    setState(() => _busy = true);
    final key = MinigameRepository.newIdempotencyKey();
    await showOpenBoxDialog(context,
        boxTier: null,
        action: () async => (await widget.repo.gacha(count, key)).results);
    try {
      final st = await widget.repo.loadState();
      if (mounted) setState(() => _pity = st.pullsSinceLegend);
    } on MinigameException {
      // Saldo tetap diperbarui dari hasil gacha; abaikan kegagalan refresh.
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    return Dialog(
      backgroundColor: c.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: ValueListenableBuilder<int?>(
            valueListenable: RewardsService.instance.balance,
            builder: (_, bal, __) {
              final balance = bal ?? 0;
              final left =
                  _pity == null ? null : MinigameConfig.pityLegend - _pity!;
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Gacha Pet',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: c.primary)),
                const SizedBox(height: 4),
                Text('Cari teman baru untuk lahanmu',
                    style: TextStyle(fontSize: 12, color: c.textMuted)),
                const SizedBox(height: 10),
                const TreasureBox(tier: PetTier.legend, size: 120),
                const SizedBox(height: 6),
                Text('Saldo: 🪙 ${formatPoints(balance)}',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary)),
                const SizedBox(height: 4),
                Text(
                  'Peluang: Common ${MinigameConfig.gachaDropRates[PetTier.common]}% · '
                  'Rare ${MinigameConfig.gachaDropRates[PetTier.rare]}% · '
                  'Legend ${MinigameConfig.gachaDropRates[PetTier.legend]}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: c.textMuted),
                ),
                if (left != null)
                  Text('Legend dijamin paling lambat $left tarikan lagi',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: c.textMuted)),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child:
                        _pullButton(c, 1, MinigameConfig.gachaCost1x, balance),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _pullButton(
                        c, 10, MinigameConfig.gachaCost10x, balance),
                  ),
                ]),
                const SizedBox(height: 6),
                Text('10x dijamin minimal 1 pet Rare',
                    style: TextStyle(fontSize: 11, color: c.textMuted)),
                const SizedBox(height: 12),
                BrandButton(
                    label: 'Kembali',
                    outlined: true,
                    expand: true,
                    onTap: _busy ? null : () => Navigator.pop(context)),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _pullButton(AdaptiveColors c, int count, int cost, int balance) {
    final enough = balance >= cost;
    return Column(children: [
      BrandButton(
        label: '${count}x  🪙 ${formatPoints(cost)}',
        expand: true,
        loading: _busy,
        onTap: enough ? () => _pull(count) : null,
      ),
      if (!enough)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Poin belum cukup',
              style: TextStyle(fontSize: 10.5, color: c.errorRed)),
        ),
    ]);
  }
}
