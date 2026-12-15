import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saves the token (encrypted) and the last organization id (plain).
class SessionStorage {
  SessionStorage([FlutterSecureStorage? secure])
  : _secure = secure ??
        const FlutterSecureStorage(
          mOptions: MacOsOptions(usesDataProtectionKeychain: false),
        );

  final FlutterSecureStorage _secure;

  static const _tokenKey = 'auth_token';
  static const _organizationKey = 'last_organization_id';

  Future<String?> readToken() async {
    try {
      return await _secure.read(key: _tokenKey);
    } catch (e) {
      // A damaged keystore must not lock the user out: treat it as signed out.
      debugPrint('Could not read the saved token: $e');
      return null;
    }
  }

  Future<void> saveToken(String token) =>
      _secure.write(key: _tokenKey, value: token);

  Future<String?> readOrganizationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_organizationKey);
  }

  Future<void> saveOrganizationId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_organizationKey, id);
  }

  /// Sign-out: forget everything, even if some call fails.
  Future<void> clearAll() async {
    try {
      await _secure.delete(key: _tokenKey);
    } catch (e) {
      debugPrint('Could not delete the saved token: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_organizationKey);
  }
}
