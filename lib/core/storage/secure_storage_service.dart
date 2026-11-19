import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../utils/api_enums.dart';

class SecureStorageService {
  SecureStorageService(this._storage);
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'kharasana_jwt_token';
  static const _refreshTokenKey = 'kharasana_refresh_token';
  static const _roleKey = 'kharasana_user_role';
  static const _userIdKey = 'kharasana_user_id';
  static const _fullNameKey = 'kharasana_user_full_name';
  static const _driverStatusKey = 'kharasana_driver_status';

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> saveRefreshToken(String refreshToken) =>
      _storage.write(key: _refreshTokenKey, value: refreshToken);

  /// حفظ التوكن ورمز التجديد معاً لتقليل فجوة التزامن
  Future<void> saveTokens({
    required String token,
    String? refreshToken,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<void> saveSession({
    required String token,
    required String role,
    required int userId,
    required String fullName,
    String? refreshToken,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _roleKey, value: role);
    await _storage.write(key: _userIdKey, value: userId.toString());
    await _storage.write(key: _fullNameKey, value: fullName);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<String?> readRole() => _storage.read(key: _roleKey);

  Future<int?> readUserId() async {
    final raw = await _storage.read(key: _userIdKey);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<String?> readFullName() => _storage.read(key: _fullNameKey);

  Future<void> saveDriverStatus(int statusIndex) async {
    if (statusIndex < 0 || statusIndex >= DriverStatus.values.length) {
      throw ArgumentError.value(
        statusIndex,
        'statusIndex',
        'Driver status index out of range',
      );
    }

    await _storage.write(
      key: _driverStatusKey,
      value: statusIndex.toString(),
    );
  }

  Future<int?> readDriverStatus() async {
    final raw = await _storage.read(key: _driverStatusKey);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _roleKey);
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _fullNameKey);
    await _storage.delete(key: _driverStatusKey);
  }

  Future<bool> hasActiveSession() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }
}
