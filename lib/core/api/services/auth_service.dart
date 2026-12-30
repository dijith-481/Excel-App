import 'dart:convert';
import 'dart:developer';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static bool _initialized = false;
  static const String _serverClientId =
      '633360185853-3dra6lnuem6go3p7t7ttl4gii4uugdo4.apps.googleusercontent.com';

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: _serverClientId,
    );
    _initialized = true;
  }

  static Future<String> login() async {
    final prefs = await SharedPreferences.getInstance();
    late String accessToken;
    try {
      await _ensureInitialized();
      final googleSignIn = GoogleSignIn.instance;
      // Do NOT call disconnect() before login — it throws when no account is linked.
      try {
        await googleSignIn.signOut();
      } catch (_) {}

      final accountInfo = await googleSignIn.authenticate();
      final googleKeys = await accountInfo.authorizationClient
          .authorizationForScopes(['email', 'profile']);
      if (googleKeys?.accessToken == null || googleKeys!.accessToken.isEmpty) {
        throw Exception('Failed to obtain access token from Google Sign-In');
      }
      accessToken = googleKeys.accessToken;
    } catch (err) {
      log('Google Sign-In error: $err', name: 'AuthService');
      throw Exception('Google Sign-In failed: $err');
    }

    try {
      final response = await http.post(
        Uri.parse('https://accounts-api.excelmec.org/api/Auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'accessToken': accessToken}),
      );
      if (response.statusCode != 200) {
        throw Exception(
          'Server responded with status code: ${response.statusCode} (${response.body})',
        );
      }
      final Map<String, dynamic> responseData = json.decode(response.body);
      final jwt = responseData['accessToken'].toString();
      final refreshToken = responseData['refreshToken'].toString();
      await prefs.setString('jwt', jwt);
      await prefs.setString('refreshToken', refreshToken);
      await prefs.setBool('isLogged', true);
    } catch (e) {
      log('Backend login error: $e', name: 'AuthService');
      throw Exception('Login failed: $e');
    }
    return 'success';
  }

  static Future<String> logout() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await prefs.remove('access_token');
    await prefs.remove('jwt');
    await prefs.remove('refreshToken');
    await prefs.setBool('isLogged', false);
    return 'success';
  }

  static Future<String> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt');
    return token ?? '';
  }
}
