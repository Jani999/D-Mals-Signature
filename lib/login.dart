import 'package:flutter/material.dart';
import 'app_state.dart';
import 'auth_service.dart';
import 'register.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _serverOnline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    final online = await AuthService.instance.isServerOnline();
    if (mounted) setState(() => _serverOnline = online);
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await AuthService.instance.login(
      username: _userCtrl.text.trim(),
      password: _passCtrl.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (result.success) {
      Navigator.pop(context, true);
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
              const SizedBox(height: 60),

              // ── Logo & Nama App ──────────────────────────────────────────
              Center(
                child: Column(children: [
                  // Logo croissant — pakai image asset, fallback ke emoji
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF6EF),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: const Color(0xFFD4A853).withOpacity(0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD4A853).withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/icon.png',
                        fit: BoxFit.contain,
                        errorBuilder: (ctx, e, s) => const Center(
                          child: Text('🥐', style: TextStyle(fontSize: 44)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Nama app
                  Text(
                    "D'Mals Signature",
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 24,
                      fontWeight: FontWeight.w400,
                      color: AppColors.deepChocolate,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Masuk ke akunmu',
                      style: TextStyle(fontSize: 13, color: AppColors.mutedText)),
                ]),
              ),
              const SizedBox(height: 40),

              // ── Server status banner ──────────────────────────────────────
              GestureDetector(
                onTap: _checkServer,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _serverOnline
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFEBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _serverOnline
                          ? const Color(0xFF66BB6A).withOpacity(0.4)
                          : AppColors.errorRed.withOpacity(0.3),
                    ),
                  ),
                  child: Row(children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _serverOnline
                            ? const Color(0xFF66BB6A)
                            : AppColors.errorRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _serverOnline
                            ? 'Server terhubung — Supabase berjalan'
                            : 'Server offline — periksa koneksi internet',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _serverOnline
                              ? const Color(0xFF2E7D32)
                              : AppColors.errorRed,
                        ),
                      ),
                    ),
                    Icon(Icons.refresh_rounded,
                        size: 16,
                        color: _serverOnline
                            ? const Color(0xFF2E7D32)
                            : AppColors.errorRed),
                  ]),
                ),
              ),
              const SizedBox(height: 16),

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

              // ── Username ───────────────────────────────────────────────────
              _label('Username'),
              const SizedBox(height: 8),
              _field(
                controller: _userCtrl,
                hint: 'Masukkan username',
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: 16),

              // ── Password ───────────────────────────────────────────────────
              _label('Password'),
              const SizedBox(height: 8),
              _field(
                controller: _passCtrl,
                hint: 'Masukkan password',
                icon: Icons.lock_outline_rounded,
                obscure: _obscure,
                onToggle: () => setState(() => _obscure = !_obscure),
              ),
              const SizedBox(height: 12),

              // ── Lupa password ──────────────────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: AppColors.cardBg,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      title: Text('Lupa Password?',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepChocolate,
                          )),
                      content: Text(
                        'Fitur reset password akan segera hadir.',
                        style:
                            TextStyle(fontSize: 13, color: AppColors.mutedText),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('OK',
                              style: TextStyle(
                                color: AppColors.deepChocolate,
                                fontWeight: FontWeight.w700,
                              )),
                        ),
                      ],
                    ),
                  ),
                  child: Text('Lupa password?',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.deepChocolate,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      )),
                ),
              ),
              const SizedBox(height: 32),

              // ── Tombol login ───────────────────────────────────────────────
              _primaryBtn(label: 'Masuk', loading: _loading, onTap: _login),
              const SizedBox(height: 16),

              // ── Ke register ────────────────────────────────────────────────
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (ctx) => const RegisterPage()),
                ).then((ok) {
                  if (ok == true && mounted) Navigator.pop(context, true);
                }),
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.softLatte, width: 1.5),
                  ),
                  child: Center(
                    child: Text('Belum punya akun? Daftar',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepChocolate,
                        )),
                  ),
                ),
              ),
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

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    VoidCallback? onToggle,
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
        controller: controller,
        obscureText: obscure,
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
