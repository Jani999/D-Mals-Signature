import 'package:flutter/material.dart';
import 'app_state.dart';
import 'auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _userCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pass2Ctrl = TextEditingController();
  bool _ob1 = true, _ob2 = true;
  bool _loading = false;
  bool _agree = false;
  String? _error;

  @override
  void dispose() {
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_agree) {
      setState(() => _error = 'Harap setujui syarat & ketentuan');
      return;
    }
    if (_passCtrl.text != _pass2Ctrl.text) {
      setState(() => _error = 'Konfirmasi password tidak cocok');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final result = await AuthService.instance.register(
      username: _userCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.success) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: AppColors.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Selamat Datang! 🎉',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.deepChocolate,
              )),
          content: Text(
            'Akun @${result.user!.username} berhasil dibuat.\nSelamat menikmati roti terbaik D\'Mals! 🥐',
            style: TextStyle(fontSize: 13, color: AppColors.mutedText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Mulai Belanja 🍞',
                  style: TextStyle(
                    color: AppColors.deepChocolate,
                    fontWeight: FontWeight.w700,
                  )),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamyWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // ── Tombol Back ────────────────────────────────────────────────
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.softLatte),
                  ),
                  child: Icon(Icons.arrow_back_ios_new_rounded,
                      size: 16, color: AppColors.deepChocolate),
                ),
              ),
              const SizedBox(height: 24),

              // ── Judul ──────────────────────────────────────────────────────
              Text('Buat Akun Baru',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepChocolate,
                  )),
              const SizedBox(height: 4),
              Text("Daftar & nikmati roti D'Mals terbaikmu",
                  style: TextStyle(fontSize: 13, color: AppColors.mutedText)),
              const SizedBox(height: 28),

              // ── Error ──────────────────────────────────────────────────────
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorRedLight,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: AppColors.errorRed.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded,
                        color: AppColors.errorRed, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(_error!,
                            style: TextStyle(
                                color: AppColors.errorRed, fontSize: 13))),
                  ]),
                ),
                const SizedBox(height: 16),
              ],

              _label('Username'),
              const SizedBox(height: 8),
              _field(_userCtrl, 'Contoh: malssignature99',
                  Icons.person_outline_rounded),
              const SizedBox(height: 14),

              _label('Email'),
              const SizedBox(height: 8),
              _field(_emailCtrl, 'contoh@email.com', Icons.email_outlined,
                  keyboard: TextInputType.emailAddress),
              const SizedBox(height: 14),

              _label('Password'),
              const SizedBox(height: 8),
              _field(
                  _passCtrl, 'Minimal 6 karakter', Icons.lock_outline_rounded,
                  obscure: _ob1, onToggle: () => setState(() => _ob1 = !_ob1)),
              const SizedBox(height: 14),

              _label('Konfirmasi Password'),
              const SizedBox(height: 8),
              _field(_pass2Ctrl, 'Ulangi password', Icons.lock_outline_rounded,
                  obscure: _ob2, onToggle: () => setState(() => _ob2 = !_ob2)),
              const SizedBox(height: 20),

              // ── Checkbox Setuju ────────────────────────────────────────────
              GestureDetector(
                onTap: () => setState(() => _agree = !_agree),
                child: Row(children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color:
                          _agree ? AppColors.deepChocolate : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _agree
                            ? AppColors.deepChocolate
                            : AppColors.softLatte,
                        width: 1.5,
                      ),
                    ),
                    child: _agree
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Saya setuju dengan Syarat & Ketentuan D'Mals Signature",
                      style:
                          TextStyle(fontSize: 13, color: AppColors.mutedText),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 28),

              _primaryBtn(
                  label: 'Daftar Sekarang',
                  loading: _loading,
                  onTap: _register),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Text(t,
      style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.deepChocolate));

  Widget _field(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    bool obscure = false,
    VoidCallback? onToggle,
    TextInputType? keyboard,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softLatte),
        boxShadow: [
          BoxShadow(
            color: AppColors.softLatte.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        keyboardType: keyboard,
        style: TextStyle(fontSize: 14, color: AppColors.solidBlack),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 14),
          prefixIcon: Icon(icon, color: AppColors.deepChocolate, size: 20),
          suffixIcon: onToggle != null
              ? GestureDetector(
                  onTap: onToggle,
                  child: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.mutedText,
                    size: 20,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  Widget _primaryBtn({
    required String label,
    required bool loading,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: loading
              ? AppColors.deepChocolate.withOpacity(0.7)
              : AppColors.deepChocolate,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.deepChocolate.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Text(label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  )),
        ),
      ),
    );
  }
}
