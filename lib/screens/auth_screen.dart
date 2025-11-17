import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';

import '../services/auth_service.dart';
import 'home_screen.dart'; // 👈 replace with your actual home page

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = AuthService();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool isLogin = true;
  bool isLoading = false;
  String? error;

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    print("🔑 Token saved locally");
  }

  Future<void> _submit() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final username = _usernameController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      final result = isLogin
          ? await _auth.login(identifier: username, password: password)
          : await _auth.register(
              username: username,
              email: email,
              password: password,
            );

      final user = result['user'];
      final token = result['token'];

      if (token != null) {
        await _saveToken(token);
      }

      print('✅ ${isLogin ? "Login" : "Registration"} success: $user');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isLogin
                ? "Welcome back, ${user['username']}!"
                : "Account created for ${user['username']} 🎉",
          ),
        ),
      );

      _usernameController.clear();
      _emailController.clear();
      _passwordController.clear();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()),
      );
    } on DioException catch (dioErr) {
      // Handle Dio-specific errors
      String message = "Something went wrong. Please try again.";
      if (dioErr.response != null) {
        final status = dioErr.response?.statusCode;
        if (status == 400 || status == 401) {
          message = "Invalid credentials. Please check your username/password.";
        } else if (status == 404) {
          message = "Server endpoint not found (404). Check API path.";
        } else if (status == 500) {
          message = "Server error. Please try again later.";
        }
      } else if (dioErr.type == DioExceptionType.connectionTimeout) {
        message = "Connection timed out. Is the server running?";
      } else if (dioErr.type == DioExceptionType.connectionError) {
        message = "Could not connect to server. Check your network.";
      }

      print("❌ Dio error: $message");
      setState(() => error = message);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      // Fallback for non-Dio errors
      print("❌ Unexpected error: $e");
      setState(() => error = "Unexpected error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Unexpected error occurred.")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isLogin ? 'Login' : 'Register')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!isLogin)
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
            TextField(
              controller: _usernameController,
              decoration: InputDecoration(
                labelText: isLogin ? 'Username or Email' : 'Username',
              ),
            ),
            TextField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(isLogin ? 'Login' : 'Register'),
            ),
            TextButton(
              onPressed: () => setState(() => isLogin = !isLogin),
              child: Text(
                isLogin
                    ? "Don't have an account? Register"
                    : "Already have an account? Login",
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }
}
