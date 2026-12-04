import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'database_helper.dart';

/// Şifreli giriş: şifre asla düz metin saklanmaz; rastgele tuz (salt) + çok turlu SHA-256.
class Auth {
  static int? userId;
  static String? username;

  static String _hash(String pw, String salt) {
    final b = utf8.encode('$salt$pw');
    var d = sha256.convert(b);
    for (var i = 0; i < 5000; i++) {
      d = sha256.convert([...d.bytes, ...b]);
    }
    return d.toString();
  }

  static String _salt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  /// Başarılıysa null, hata varsa mesaj döner.
  static Future<String?> register(String name, String pw) async {
    name = name.trim();
    if (name.length < 3) return 'Kullanıcı adı en az 3 karakter olmalı';
    if (pw.length < 6) return 'Şifre en az 6 karakter olmalı';
    if (await Db.instance.userByName(name) != null) return 'Bu kullanıcı adı zaten alınmış';
    final salt = _salt();
    final id = await Db.instance.insertUser(name, salt, _hash(pw, salt));
    userId = id;
    username = name;
    return null;
  }

  static Future<String?> login(String name, String pw) async {
    final u = await Db.instance.userByName(name.trim());
    if (u == null || _hash(pw, u['salt'] as String) != u['hash']) {
      return 'Kullanıcı adı veya şifre hatalı';
    }
    userId = u['id'] as int;
    username = u['username'] as String;
    return null;
  }

  static void logout() {
    userId = null;
    username = null;
  }
}
