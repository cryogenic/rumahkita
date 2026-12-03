import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Host API. Dalam emulator Android, 10.0.2.2 merujuk kepada host (Windows).
const String kApiHost = String.fromEnvironment(
  'API_HOST',
  defaultValue: 'http://10.0.2.2:8000/api/v1',
);

class SessionStore {
  static const _tokenKey = 'rk_token';

  Future<String?> readToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }
}

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore());

// StateProvider sedang deprecated; gunakan NotifierProvider ringkas.
class AuthTokenNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? token) => state = token;
}

final authTokenProvider =
    NotifierProvider<AuthTokenNotifier, String?>(AuthTokenNotifier.new);
