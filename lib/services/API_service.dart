import 'package:dio/dio.dart';
import 'api_client.dart';
import 'secure_storage.dart';

class ApiService {
  final Dio _dio = ApiClient().dio;

  // 🔑 Register
  Future<Map<String, dynamic>> register(
    String username,
    String email,
    String password,
  ) async {
    final resp = await _dio.post(
      '/auth/register',
      data: {'username': username, 'email': email, 'password': password},
    );
    return _handleAuthResponse(resp);
  }

  // 🔑 Login
  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final resp = await _dio.post(
      '/auth/login',
      data: {'identifier': identifier, 'password': password},
    );
    return _handleAuthResponse(resp);
  }

  // 👤 Get profile
  Future<Map<String, dynamic>> getProfile() async {
    final resp = await _dio.get('/auth/me');
    return resp.data as Map<String, dynamic>;
  }

  // 📤 Upload avatar
  Future<Response> uploadAvatar(String filePath) async {
    final fileName = filePath.split('/').last;
    final formData = FormData.fromMap({
      'avatar': await MultipartFile.fromFile(filePath, filename: fileName),
    });

    return _dio.post(
      '/users/me/avatar',
      data: formData,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
    );
  }

  // 🚪 Logout
  Future<void> logout() async => await SecureStorage.deleteToken();

  // 🔒 Check login state
  Future<bool> isLoggedIn() async {
    final token = await SecureStorage.readToken();
    return token != null && token.isNotEmpty;
  }

  // Shared logic for login/register
  Future<Map<String, dynamic>> _handleAuthResponse(Response resp) async {
    final data = resp.data as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token != null && token.isNotEmpty) {
      await SecureStorage.saveToken(token);
    }
    return data;
  }
}
