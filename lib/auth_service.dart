import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const projectUrl = 'https://jwojjaugjrzdklcsknsh.supabase.co';
  static const anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imp3b2pqYXVnanJ6ZGtsY3NrbnNoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczNDE4MjQsImV4cCI6MjA5MjkxNzgyNH0.LGWJHQ3tdhSPA7iFssjRBmlXokOGcG_lQOanGH7i7KM';
}

final _sb = Supabase.instance.client;

// ═══════════════════════════════════════════════════════════════════════════════
// MODELS
// ═══════════════════════════════════════════════════════════════════════════════

class UserModel {
  final String id;
  String username;
  String email;
  String password;
  String fullName;
  String phone;
  String birthDate;
  String gender;
  String? avatarPath;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.password = '',
    this.fullName = '',
    this.phone = '',
    this.birthDate = '',
    this.gender = '',
    this.avatarPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'birth_date': birthDate,
        'gender': gender,
        'avatar_path': avatarPath,
      };

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'].toString(),
        username: j['username'] ?? '',
        email: j['email'] ?? '',
        fullName: j['full_name'] ?? '',
        phone: j['phone'] ?? '',
        birthDate: j['birth_date'] ?? '',
        gender: j['gender'] ?? '',
        avatarPath: j['avatar_path'],
      );
}

// ── Order Item ────────────────────────────────────────────────────────────────
class OrderItem {
  final String name;
  final String emoji;
  final int qty;
  final int priceValue;

  const OrderItem({
    required this.name,
    required this.emoji,
    required this.qty,
    required this.priceValue,
  });

  int get subtotal => qty * priceValue;

  Map<String, dynamic> toJson() => {
        'name': name,
        'emoji': emoji,
        'qty': qty,
        'price_value': priceValue,
      };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        name: j['name'],
        emoji: j['emoji'],
        qty: j['qty'],
        priceValue: j['price_value'] ?? j['priceValue'] ?? 0,
      );
}

// ── Order Model — sekarang include paymentMethod ───────────────────────────────
class OrderModel {
  final String id;
  final String userId;
  final List<OrderItem> items;
  final int totalPrice;
  final String status;
  final DateTime createdAt;
  final String
      paymentMethod; // ← BARU: 'bca' | 'bri' | 'gopay' | 'dana' | 'qris'

  const OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.paymentMethod = 'qris', // default fallback
  });

  int get totalItems => items.fold(0, (s, i) => s + i.qty);

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'items': items.map((i) => i.toJson()).toList(),
        'total_price': totalPrice,
        'status': status,
        'payment_method': paymentMethod, // ← kirim ke Supabase
      };

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
        id: j['id'].toString(),
        userId: j['user_id'].toString(),
        items: (j['items'] as List).map((i) => OrderItem.fromJson(i)).toList(),
        totalPrice: j['total_price'] ?? j['totalPrice'] ?? 0,
        status: j['status'] ?? 'pending',
        createdAt: DateTime.parse(j['created_at'] ?? j['createdAt']),
        paymentMethod: j['payment_method'] ?? 'qris', // ← baca dari Supabase
      );
}

// ── Auth Result ───────────────────────────────────────────────────────────────
class AuthResult {
  final bool success;
  final String message;
  final UserModel? user;
  const AuthResult({required this.success, required this.message, this.user});
}

// ═══════════════════════════════════════════════════════════════════════════════
// AUTH SERVICE
// ═══════════════════════════════════════════════════════════════════════════════
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<bool> isServerOnline() async {
    try {
      await _sb.from('profiles').select('id').limit(1);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> restoreSession() async {
    try {
      final sbUser = _sb.auth.currentUser;
      if (sbUser == null) return;
      final data =
          await _sb.from('profiles').select().eq('id', sbUser.id).maybeSingle();
      if (data != null) {
        _currentUser = UserModel.fromJson({
          ...data,
          'email': sbUser.email ?? '',
        });
      }
    } catch (e) {
      _currentUser = null;
    }
  }

  Future<AuthResult> login({
    required String username,
    required String password,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return const AuthResult(
          success: false, message: 'Username/email dan password wajib diisi');
    }
    try {
      String emailToUse = username.trim();
      if (!emailToUse.contains('@')) {
        final profileData = await _sb
            .from('profiles')
            .select('email')
            .eq('username', username.trim())
            .maybeSingle();
        if (profileData == null) {
          return const AuthResult(
              success: false, message: 'Username tidak ditemukan');
        }
        emailToUse = profileData['email'];
      }
      final response = await _sb.auth.signInWithPassword(
        email: emailToUse,
        password: password,
      );
      if (response.user == null) {
        return const AuthResult(
            success: false, message: 'Login gagal, coba lagi');
      }
      final profileData = await _sb
          .from('profiles')
          .select()
          .eq('id', response.user!.id)
          .maybeSingle();
      _currentUser = UserModel.fromJson({
        ...?profileData,
        'id': response.user!.id,
        'email': response.user!.email ?? '',
      });
      return AuthResult(
          success: true, message: 'Login berhasil!', user: _currentUser);
    } on AuthException catch (e) {
      String msg = 'Username atau password salah';
      if (e.message.contains('Email not confirmed')) {
        msg = 'Email belum dikonfirmasi. Cek inbox kamu.';
      } else if (e.message.contains('Invalid login')) {
        msg = 'Username atau password salah';
      }
      return AuthResult(success: false, message: msg);
    } catch (e) {
      return AuthResult(
          success: false,
          message: 'Gagal terhubung ke server. Cek koneksi internet.');
    }
  }

  Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
  }) async {
    if (username.trim().length < 3) {
      return const AuthResult(
          success: false, message: 'Username minimal 3 karakter');
    }
    if (!email.contains('@') || !email.contains('.')) {
      return const AuthResult(
          success: false, message: 'Format email tidak valid');
    }
    if (password.length < 6) {
      return const AuthResult(
          success: false, message: 'Password minimal 6 karakter');
    }
    try {
      final existingUsername = await _sb
          .from('profiles')
          .select('id')
          .eq('username', username.trim())
          .maybeSingle();
      if (existingUsername != null) {
        return const AuthResult(
            success: false, message: 'Username sudah digunakan');
      }
      final response = await _sb.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'username': username.trim()},
      );
      if (response.user == null) {
        return const AuthResult(
            success: false, message: 'Registrasi gagal, coba lagi');
      }
      await _sb.from('profiles').upsert({
        'id': response.user!.id,
        'username': username.trim(),
        'email': email.trim().toLowerCase(),
        'full_name': '',
        'phone': '',
        'birth_date': '',
        'gender': '',
        'avatar_path': null,
      });
      _currentUser = UserModel(
        id: response.user!.id,
        username: username.trim(),
        email: email.trim().toLowerCase(),
      );
      return AuthResult(
          success: true, message: 'Registrasi berhasil!', user: _currentUser);
    } on AuthException catch (e) {
      String msg = 'Registrasi gagal';
      if (e.message.contains('already registered')) {
        msg = 'Email sudah terdaftar';
      } else if (e.message.contains('Password should be')) {
        msg = 'Password terlalu lemah';
      }
      return AuthResult(success: false, message: msg);
    } catch (e) {
      return AuthResult(
          success: false, message: 'Gagal terhubung ke server.\n$e');
    }
  }

  Future<void> logout() async {
    await _sb.auth.signOut();
    _currentUser = null;
  }

  Future<AuthResult> updateProfile(UserModel updated) async {
    try {
      final conflict = await _sb
          .from('profiles')
          .select('id')
          .eq('username', updated.username)
          .neq('id', updated.id)
          .maybeSingle();
      if (conflict != null) {
        return const AuthResult(
            success: false, message: 'Username sudah digunakan');
      }
      await _sb.from('profiles').update({
        'username': updated.username,
        'full_name': updated.fullName,
        'phone': updated.phone,
        'birth_date': updated.birthDate,
        'gender': updated.gender,
        'avatar_path': updated.avatarPath,
      }).eq('id', updated.id);
      _currentUser = updated;
      return AuthResult(
          success: true,
          message: 'Profil berhasil diperbarui',
          user: _currentUser);
    } catch (e) {
      return AuthResult(success: false, message: 'Gagal update profil: $e');
    }
  }

  Future<AuthResult> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (_currentUser == null) {
      return const AuthResult(success: false, message: 'Belum login');
    }
    if (newPassword.length < 6) {
      return const AuthResult(
          success: false, message: 'Password baru minimal 6 karakter');
    }
    try {
      final verifyResult = await _sb.auth.signInWithPassword(
        email: _currentUser!.email,
        password: oldPassword,
      );
      if (verifyResult.user == null) {
        return const AuthResult(
            success: false, message: 'Password lama tidak sesuai');
      }
      await _sb.auth.updateUser(UserAttributes(password: newPassword));
      return const AuthResult(
          success: true, message: 'Password berhasil diubah');
    } on AuthException catch (_) {
      return const AuthResult(
          success: false, message: 'Password lama tidak sesuai');
    } catch (e) {
      return AuthResult(success: false, message: 'Gagal mengubah password: $e');
    }
  }

  // ── SAVE ORDER — sekarang termasuk payment_method ─────────────────────────
  Future<bool> saveOrder(OrderModel order) async {
    try {
      await _sb.from('orders').insert(order.toJson());
      return true;
    } catch (e) {
      print('❌ saveOrder error: $e');
      return false;
    }
  }

  Future<List<OrderModel>> getMyOrders() async {
    if (_currentUser == null) return [];
    try {
      final data = await _sb
          .from('orders')
          .select()
          .eq('user_id', _currentUser!.id)
          .order('created_at', ascending: false);
      return (data as List).map((e) => OrderModel.fromJson(e)).toList();
    } catch (e) {
      print('❌ getMyOrders error: $e');
      return [];
    }
  }
}
