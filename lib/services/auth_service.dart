import 'package:dio/dio.dart';
import 'api_client.dart';
import 'secure_storage.dart';

class AuthService {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final resp = await _dio.post(
      '/auth/register', // 👈 no /api here, handled by ApiClient baseUrl
      data: {'username': username, 'email': email, 'password': password},
    );
    return _handleAuthResponse(resp);
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final resp = await _dio.post(
      '/auth/login',
      data: {'identifier': identifier, 'password': password},
    );
    return _handleAuthResponse(resp);
  }

  Future<Map<String, dynamic>> getProfile() async {
    final resp = await _dio.get('/auth/me');
    return resp.data as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await SecureStorage.deleteToken();
  }

  Future<bool> isLoggedIn() async {
    final token = await SecureStorage.readToken();
    return token != null && token.isNotEmpty;
  }

  Future<Map<String, dynamic>> _handleAuthResponse(Response resp) async {
    final data = resp.data as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await SecureStorage.saveToken(token);
    }
    return data;
  }
}
