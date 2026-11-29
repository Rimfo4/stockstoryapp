import 'package:shared_preferences/shared_preferences.dart';

/// 로그인 토큰(JWT)을 기기에 저장해 앱을 다시 켜도 로그인을 유지한다.
class TokenStore {
  static const _key = 'auth_token';

  static Future<String?> load() async => (await SharedPreferences.getInstance()).getString(_key);

  static Future<void> save(String token) async => (await SharedPreferences.getInstance()).setString(_key, token);

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}
