import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'auth_service.dart';
import 'login.dart';
import 'order_history.dart';
import 'theme_manager.dart';
import 'points.dart';
import 'minigame/minigame_page.dart';
import 'minigame/minigame_repository.dart';
import 'notifications_page.dart';
import 'custom_bread.dart';

class ProfilePage extends StatefulWidget {
  final VoidCallback? onUpdate;
  const ProfilePage({super.key, this.onUpdate});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _auth = AuthService.instance;
  final _picker = ImagePicker();

  void _refresh() {
    setState(() {});
    widget.onUpdate?.call();
  }

  // ── Navigasi dengan fade ─────────────────────────────────────────────────
  void _fadeTo(Widget page) {
    Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (ctx, a, __) => page,
          transitionsBuilder: (ctx2, a, _s, child) => FadeTransition(
            opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut),
            child: child,
          ),
          transitionDuration: const Duration(milliseconds: 280),
        ));
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
          source: source, imageQuality: 80, maxWidth: 600);
      if (picked == null) return;
      final user = _auth.currentUser!;
      final updated = UserModel(
        id: user.id,
        username: user.username,
        email: user.email,
        password: user.password,
        fullName: user.fullName,
        phone: user.phone,
        birthDate: user.birthDate,
        gender: user.gender,
        avatarPath: picked.path,
      );
      await _auth.updateProfile(updated);
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal memilih foto: $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  void _showAvatarOptions(AdaptiveColors c) {
    final user = _auth.currentUser!;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                  color: c.accent, borderRadius: BorderRadius.circular(2))),
          Text('Ubah Foto Profil',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: c.primary)),
          const SizedBox(height: 20),
          _sheetOption(
              icon: Icons.photo_library_outlined,
              label: 'Pilih dari Galeri',
              c: c,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickImage(ImageSource.gallery);
              }),
          const SizedBox(height: 12),
          _sheetOption(
              icon: Icons.camera_alt_outlined,
              label: 'Ambil Foto dari Kamera',
              c: c,
              onTap: () {
                Navigator.pop(sheetCtx);
                _pickImage(ImageSource.camera);
              }),
          if (user.avatarPath != null) ...[
            const SizedBox(height: 12),
            _sheetOption(
                icon: Icons.delete_outline_rounded,
                label: 'Hapus Foto',
                c: c,
                color: c.errorRed,
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final u = UserModel(
                      id: user.id,
                      username: user.username,
                      email: user.email,
                      password: user.password,
                      fullName: user.fullName,
                      phone: user.phone,
                      birthDate: user.birthDate,
                      gender: user.gender,
                      avatarPath: null);
                  await _auth.updateProfile(u);
                  _refresh();
                }),
          ],
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _sheetOption(
      {required IconData icon,
      required String label,
      required VoidCallback onTap,
      required AdaptiveColors c,
      Color? color}) {
    final cl = color ?? c.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cl.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cl.withOpacity(0.15)),
        ),
        child: Row(children: [
          Icon(icon, color: cl, size: 22),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, color: cl)),
        ]),
      ),
    );
  }

  Future<void> _logout(AdaptiveColors c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keluar?',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: c.primary)),
        content: Text('Kamu akan keluar dari akun ini.',
            style: TextStyle(fontSize: 13, color: c.textMuted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Batal', style: TextStyle(color: c.textMuted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Keluar',
                  style: TextStyle(
                      color: c.errorRed, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (confirm == true) {
      await _auth.logout();
      widget.onUpdate?.call();
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AdaptiveColors(context);
    final user = _auth.currentUser;

    if (user == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (ctx) => const LoginPage()));
      });
      return Scaffold(
          backgroundColor: c.background,
          body: Center(child: CircularProgressIndicator(color: c.primary)));
    }

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(c)),
            SliverToBoxAdapter(child: _buildAvatar(user, c)),
            SliverToBoxAdapter(child: _buildInfoCard(user, c)),
            SliverToBoxAdapter(child: _buildMenuCard(c)),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(children: [
        GestureDetector(
          onTap: () => Navigator.popUntil(context, (r) => r.isFirst),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: c.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border)),
            child: Icon(Icons.arrow_back_ios_new_rounded,
                size: 16, color: c.primary),
          ),
        ),
        const SizedBox(width: 16),
        Text('Profil Saya',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: c.primary,
                letterSpacing: -0.5)),
        const Spacer(),
        GestureDetector(
          onTap: _openEditProfile,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: c.primary, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.edit_outlined, color: c.cardBg, size: 14),
              const SizedBox(width: 6),
              Text('Edit',
                  style: TextStyle(
                      color: c.cardBg,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildAvatar(UserModel user, AdaptiveColors c) {
    final initials = user.fullName.isNotEmpty
        ? user.fullName
            .trim()
            .split(' ')
            .where((w) => w.isNotEmpty)
            .map((w) => w[0].toUpperCase())
            .take(2)
            .join()
        : user.username[0].toUpperCase();

    final colors = [
      const Color(0xFF4E342E),
      const Color(0xFF5D4037),
      const Color(0xFF6D4C41),
      const Color(0xFF795548),
      const Color(0xFF3E2723)
    ];
    final colorIdx = user.username.codeUnitAt(0) % colors.length;
    final hasPhoto =
        user.avatarPath != null && File(user.avatarPath!).existsSync();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(children: [
          Stack(children: [
            GestureDetector(
              onTap: () => _showAvatarOptions(c),
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.accent, width: 3)),
                child: ClipOval(
                  child: hasPhoto
                      ? Image.file(File(user.avatarPath!),
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, e, s) =>
                              _initials(initials, colors[colorIdx]))
                      : _initials(initials, colors[colorIdx]),
                ),
              ),
            ),
            Positioned(
                bottom: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () => _showAvatarOptions(c),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: c.background, width: 2)),
                    child: Icon(Icons.camera_alt_rounded,
                        color: c.cardBg, size: 14),
                  ),
                )),
          ]),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _showAvatarOptions(c),
            child: Text('Ganti Foto',
                style: TextStyle(
                    fontSize: 12,
                    color: c.primary,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline)),
          ),
          const SizedBox(height: 14),
          Text(user.fullName.isNotEmpty ? user.fullName : user.username,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: c.primary)),
          const SizedBox(height: 4),
          Text('@${user.username}',
              style: TextStyle(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: c.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.primary.withOpacity(0.15)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Text('☕', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 6),
              Text('Coffee Member',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.primary)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _initials(String text, Color color) => Container(
        color: color,
        child: Center(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: Colors.white))),
      );

  Widget _buildInfoCard(UserModel user, AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Informasi Akun',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: c.primary)),
          const SizedBox(height: 14),
          _infoRow(Icons.person_outline_rounded, 'Username', user.username, c),
          Divider(color: c.border, height: 1),
          _infoRow(Icons.email_outlined, 'Email',
              user.email.isNotEmpty ? user.email : '—', c),
          Divider(color: c.border, height: 1),
          _infoRow(Icons.phone_outlined, 'No. HP',
              user.phone.isNotEmpty ? user.phone : '—', c),
          Divider(color: c.border, height: 1),
          _infoRow(Icons.cake_outlined, 'Tgl Lahir',
              user.birthDate.isNotEmpty ? user.birthDate : '—', c),
          Divider(color: c.border, height: 1),
          _infoRow(Icons.wc_rounded, 'Jenis Kelamin',
              user.gender.isNotEmpty ? user.gender : '—', c),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              color: c.accent.withOpacity(0.3),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: c.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: c.textMuted)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary)),
          ],
        )),
      ]),
    );
  }

  Widget _buildMenuCard(AdaptiveColors c) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(children: [
        // Menu utama
        _menuGroup(c, [
          _menuItem(Icons.edit_outlined, 'Edit Profil',
              c: c, onTap: _openEditProfile),
          _menuItem(Icons.lock_outline_rounded, 'Ganti Password',
              c: c, onTap: _openChangePassword),
          _menuItem(Icons.history_rounded, 'Riwayat Pesanan',
              c: c, onTap: () => _fadeTo(const OrderHistoryPage())),
          _menuItem(Icons.bakery_dining_outlined, 'Custom Roti',
              c: c,
              onTap: () => _fadeTo(CustomBreadPage(onUpdate: _refresh))),
        ]),
        const SizedBox(height: 12),

        // Menu poin & gacha
        _menuGroup(c, [
          _menuItem(Icons.toll_outlined, 'Poin & Reward',
              c: c, onTap: () => _fadeTo(const PointsPage())),
          _menuItem(Icons.pets_outlined, 'Minigame',
              c: c, onTap: () => _fadeTo(const MinigamePage())),
        ]),
        const SizedBox(height: 12),

        // Menu lainnya
        _menuGroup(c, [
          ValueListenableBuilder<int>(
            valueListenable: MinigameRepository.instance.unread,
            builder: (_, unread, __) => _menuItem(
                Icons.notifications_outlined, 'Notifikasi',
                c: c,
                badge: unread,
                onTap: () => _fadeTo(const NotificationsPage())),
          ),
          _menuItem(Icons.help_outline_rounded, 'Bantuan & FAQ',
              c: c, onTap: () => _comingSoon('Bantuan', c)),
          _menuItem(Icons.info_outline_rounded, 'Tentang Aplikasi',
              c: c, onTap: () => _comingSoon('Tentang Aplikasi', c)),
        ]),
        const SizedBox(height: 12),

        // ── PREFERENCES ─────────────────────────────────────────────────────
        _menuGroup(c, [
          _preferencesItem(c),
        ]),
        const SizedBox(height: 12),

        // Logout
        _menuGroup(c, [
          _menuItem(Icons.logout_rounded, 'Keluar',
              c: c, color: c.errorRed, onTap: () => _logout(c)),
        ]),
      ]),
    );
  }

  Widget _menuGroup(AdaptiveColors c, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.border)),
      child: Column(children: children),
    );
  }

  Widget _menuItem(IconData icon, String label,
      {required AdaptiveColors c,
      Color? color,
      int badge = 0,
      required VoidCallback onTap}) {
    final cl = color ?? c.primary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: cl.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: cl, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500, color: cl))),
          if (badge > 0)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                  color: c.errorRed, borderRadius: BorderRadius.circular(10)),
              child: Text(badge > 99 ? '99+' : '$badge',
                  semanticsLabel: '$badge belum dibaca',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            ),
          Icon(Icons.chevron_right_rounded, color: c.textMuted, size: 20),
        ]),
      ),
    );
  }

  // ── Preferences Item dengan toggle dark mode ─────────────────────────────
  Widget _preferencesItem(AdaptiveColors c) {
    final tm = ThemeManager.instance;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(children: [
        // Header preferences
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: c.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.tune_rounded, color: c.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text('Preferences',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.primary))),
        ]),
        const SizedBox(height: 14),

        // Dark mode toggle
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Row(children: [
            // Icon tema
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                tm.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                key: ValueKey(tm.isDark),
                color: tm.isDark
                    ? const Color(0xFFFFD54F)
                    : const Color(0xFFFF8F00),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tm.isDark ? 'Mode Gelap' : 'Mode Terang',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.textPrimary)),
                  Text(
                      tm.isDark
                          ? 'Tampilan gelap aktif'
                          : 'Tampilan terang aktif',
                      style: TextStyle(fontSize: 11, color: c.textMuted)),
                ],
              ),
            ),
            // Toggle switch
            GestureDetector(
              onTap: () {
                tm.toggle();
                setState(() {});
                widget.onUpdate?.call();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 50,
                height: 28,
                decoration: BoxDecoration(
                  color: tm.isDark ? const Color(0xFF5D4037) : c.accent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: tm.isDark ? const Color(0xFF8D6E63) : c.border,
                    width: 1,
                  ),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  alignment:
                      tm.isDark ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: tm.isDark ? const Color(0xFFFFD54F) : c.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      tm.isDark
                          ? Icons.nightlight_round
                          : Icons.wb_sunny_rounded,
                      size: 12,
                      color: tm.isDark ? const Color(0xFF3E2723) : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  void _comingSoon(String fitur, AdaptiveColors c) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      duration: const Duration(seconds: 2),
      content: Text('$fitur segera hadir 🚀',
          style: TextStyle(color: c.cardBg, fontSize: 13)),
    ));
  }

  void _openEditProfile() {
    final user = _auth.currentUser!;
    final c = AdaptiveColors(context);
    final nameCtrl = TextEditingController(text: user.fullName);
    final emailCtrl = TextEditingController(text: user.email);
    final phoneCtrl = TextEditingController(text: user.phone);
    final birthCtrl = TextEditingController(text: user.birthDate);
    String selectedGender = user.gender;
    bool saving = false;
    String? errMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setModal) => Padding(
          padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                      child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(2)))),
                  Text('Edit Profil',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: c.primary)),
                  const SizedBox(height: 20),
                  if (errMsg != null) ...[
                    Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                            color: c.errorRedLight,
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(errMsg!,
                            style: TextStyle(color: c.errorRed, fontSize: 13))),
                    const SizedBox(height: 12),
                  ],
                  _sheetField('Nama Lengkap', nameCtrl,
                      Icons.person_outline_rounded, c),
                  const SizedBox(height: 12),
                  _sheetField('Email', emailCtrl, Icons.email_outlined, c,
                      keyboard: TextInputType.emailAddress),
                  const SizedBox(height: 12),
                  _sheetField('No. HP', phoneCtrl, Icons.phone_outlined, c,
                      keyboard: TextInputType.phone),
                  const SizedBox(height: 12),
                  _sheetField('Tanggal Lahir (DD/MM/YYYY)', birthCtrl,
                      Icons.cake_outlined, c),
                  const SizedBox(height: 12),
                  Text('Jenis Kelamin',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.primary)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                        color: c.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.border)),
                    child: DropdownButtonFormField<String>(
                      value: selectedGender.isEmpty ? null : selectedGender,
                      dropdownColor: c.cardBg,
                      decoration: InputDecoration(
                          border: InputBorder.none,
                          prefixIcon: Icon(Icons.wc_rounded,
                              color: c.primary, size: 20),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4)),
                      hint: Text('Pilih',
                          style: TextStyle(color: c.textMuted, fontSize: 14)),
                      items: ['Laki-laki', 'Perempuan']
                          .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g,
                                  style: TextStyle(
                                      fontSize: 14, color: c.textPrimary))))
                          .toList(),
                      onChanged: (v) =>
                          setModal(() => selectedGender = v ?? ''),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: saving
                        ? null
                        : () async {
                            setModal(() => saving = true);
                            final updated = UserModel(
                                id: user.id,
                                username: user.username,
                                email: emailCtrl.text.trim(),
                                password: user.password,
                                fullName: nameCtrl.text.trim(),
                                phone: phoneCtrl.text.trim(),
                                birthDate: birthCtrl.text.trim(),
                                gender: selectedGender,
                                avatarPath: user.avatarPath);
                            final result = await _auth.updateProfile(updated);
                            if (!mounted) return;
                            setModal(() => saving = false);
                            if (result.success) {
                              Navigator.pop(sheetCtx);
                              _refresh();
                            } else {
                              setModal(() => errMsg = result.message);
                            }
                          },
                    child: Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        color: saving ? c.primary.withOpacity(0.6) : c.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                          child: saving
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: c.cardBg, strokeWidth: 2.5))
                              : Text('Simpan Perubahan',
                                  style: TextStyle(
                                      color: c.cardBg,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700))),
                    ),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  Widget _sheetField(
      String label, TextEditingController ctrl, IconData icon, AdaptiveColors c,
      {TextInputType? keyboard, String? hint}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: c.primary)),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border)),
        child: TextField(
          controller: ctrl,
          keyboardType: keyboard,
          style: TextStyle(fontSize: 14, color: c.textPrimary),
          decoration: InputDecoration(
              hintText: hint ?? 'Isi $label',
              hintStyle: TextStyle(color: c.textMuted, fontSize: 14),
              prefixIcon: Icon(icon, color: c.primary, size: 20),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        ),
      ),
    ]);
  }

  void _openChangePassword() {
    final c = AdaptiveColors(context);
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final new2Ctrl = TextEditingController();
    bool saving = false;
    bool ob1 = true, ob2 = true, ob3 = true;
    String? errMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.cardBg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setModal) => Padding(
          padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                            color: c.accent,
                            borderRadius: BorderRadius.circular(2)))),
                Text('Ganti Password',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: c.primary)),
                const SizedBox(height: 20),
                if (errMsg != null) ...[
                  Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: c.errorRedLight,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text(errMsg!,
                          style: TextStyle(color: c.errorRed, fontSize: 13))),
                  const SizedBox(height: 12),
                ],
                _passField('Password Lama', oldCtrl, ob1,
                    () => setModal(() => ob1 = !ob1), c),
                const SizedBox(height: 12),
                _passField('Password Baru', newCtrl, ob2,
                    () => setModal(() => ob2 = !ob2), c),
                const SizedBox(height: 12),
                _passField('Konfirmasi Password Baru', new2Ctrl, ob3,
                    () => setModal(() => ob3 = !ob3), c),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: saving
                      ? null
                      : () async {
                          if (newCtrl.text != new2Ctrl.text) {
                            setModal(() =>
                                errMsg = 'Konfirmasi password tidak cocok');
                            return;
                          }
                          setModal(() => saving = true);
                          final result = await _auth.changePassword(
                              oldPassword: oldCtrl.text,
                              newPassword: newCtrl.text);
                          if (!mounted) return;
                          setModal(() => saving = false);
                          if (result.success) {
                            Navigator.pop(sheetCtx);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: c.primary,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              content: Text('Password berhasil diubah ✅',
                                  style:
                                      TextStyle(color: c.cardBg, fontSize: 13)),
                            ));
                          } else {
                            setModal(() => errMsg = result.message);
                          }
                        },
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      color: saving ? c.primary.withOpacity(0.6) : c.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                        child: saving
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: c.cardBg, strokeWidth: 2.5))
                            : Text('Simpan Password',
                                style: TextStyle(
                                    color: c.cardBg,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700))),
                  ),
                ),
              ]),
        ),
      ),
    );
  }

  Widget _passField(String label, TextEditingController ctrl, bool obscure,
      VoidCallback toggle, AdaptiveColors c) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: c.primary)),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
            color: c.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border)),
        child: TextField(
          controller: ctrl,
          obscureText: obscure,
          style: TextStyle(fontSize: 14, color: c.textPrimary),
          decoration: InputDecoration(
              hintText: '••••••',
              hintStyle: TextStyle(color: c.textMuted, fontSize: 14),
              prefixIcon:
                  Icon(Icons.lock_outline_rounded, color: c.primary, size: 20),
              suffixIcon: GestureDetector(
                  onTap: toggle,
                  child: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: c.textMuted,
                      size: 20)),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        ),
      ),
    ]);
  }
}
