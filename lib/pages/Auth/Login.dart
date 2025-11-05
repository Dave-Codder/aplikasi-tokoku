import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:tokoku_app/pages/Auth/Register.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  static const primaryColor = Color(0xFF3B1F7F);

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isFormValid = false;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
    _emailController.addListener(_validateForm);
    _passwordController.addListener(_validateForm);
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    // Cukup periksa apakah token ada. Halaman Utama akan menangani validasi.
    if (token != null && token.isNotEmpty) {
      print('Token ditemukan, mengarahkan ke halaman utama.');
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/utama');
      }
    } else {
      print('Token tidak ditemukan, tetap di halaman login.');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _validateForm() {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final filled = email.isNotEmpty && password.isNotEmpty;
    if (filled != _isFormValid) {
      setState(() => _isFormValid = filled);
    }
  }

  Future<void> _login() async {
    final url = Uri.parse('$BASE_URL/api/login');
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'email': email, 'password': password}),
      );

      print('Login Response Status: ${response.statusCode}');
      print('Login Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        final userId = data['id'] ?? data['user_id'] ?? 0;
        final userName = data['name'] ?? data['user']?['name'] ?? 'User';
        final userEmail = data['email'] ?? data['user']?['email'] ?? email;
        final saldo = data['saldo'] ?? 0;
        final token = data['access_token'] ?? data['token'];
        if (token == null) {
          throw Exception('Token tidak ditemukan dalam respons API.');
        }

        // Simpan data sesi secara paralel untuk performa lebih baik
        await Future.wait([
          prefs.setBool('isLoggedIn', true),
          prefs.setString('token', token),
          prefs.setInt('user_id', userId),
          prefs.setString('user_name', userName),
          prefs.setString('user_email', userEmail),
          prefs.setInt('saldo', saldo),
          prefs.setInt('jumlahTransaksi', 0), // Default value
        ]);
        AwesomeDialog(
          context: context,
          dialogType: DialogType.success,
          animType: AnimType.bottomSlide,
          title: 'Login Berhasil',
          desc: 'Selamat datang, $userName !',
          btnOkText: 'OK',
          btnOkOnPress: () {
            if (mounted) {
              Navigator.pushReplacementNamed(context, '/utama');
            }
          },
          btnOkColor: Colors.green,
        ).show();
      } else {
        final data = jsonDecode(response.body);
        String errorMessage = 'Terjadi kesalahan saat login';

        if (response.statusCode == 401) {
          errorMessage = data['message'] ?? 'Email atau password salah';
        } else if (response.statusCode == 422) {
          final errors = data['errors'];
          if (errors != null && errors is Map) {
            errorMessage = 'Validasi gagal:\n';
            errors.forEach((key, value) {
              if (value is List && value.isNotEmpty) {
                String errorDetail = value[0];
                if (errorDetail == 'validation.min.string') {
                  errorMessage += '- Password harus minimal 8 karakter\n';
                } else if (errorDetail == 'validation.email') {
                  errorMessage += '- Email tidak valid\n';
                } else {
                  errorMessage += '- $errorDetail\n';
                }
              }
            });
          }
        } else if (response.statusCode == 403) {
          errorMessage = data['message'] ?? 'Akses ditolak';
        } else if (response.statusCode == 404) {
          errorMessage = 'Endpoint tidak ditemukan';
        } else if (data['message'] != null) {
          errorMessage = data['message'];
        }

        AwesomeDialog(
          context: context,
          dialogType: DialogType.error,
          animType: AnimType.bottomSlide,
          title: 'Login Gagal',
          desc: errorMessage.trim(),
          btnOkText: 'OK',
          btnOkOnPress: () {},
          btnOkColor: Colors.red,
        ).show();
      }
    } catch (e) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.bottomSlide,
        title: 'Error',
        desc: 'Terjadi kesalahan tidak terduga: $e',
        btnOkText: 'OK',
        btnOkOnPress: () {},
        btnOkColor: Colors.red,
      ).show();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 38),
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.2),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(80),
                          border: Border.all(color: Colors.white, width: 1),
                          shape: BoxShape.rectangle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/Tokoku.jpg',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'TokoKu',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Login',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF3B1F7F),
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Alamat Email',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          hintText: 'Alamat Email',
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(
                              color: primaryColor,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Password',
                        style: TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: const BorderSide(
                              color: primaryColor,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              _isLoading || !_isFormValid ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child:
                              _isLoading
                                  ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                  : const Text(
                                    'LOGIN',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Belum punya akun?',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const Register()),
                );
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Daftar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
