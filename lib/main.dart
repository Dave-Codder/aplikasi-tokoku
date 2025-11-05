import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Auth/Login.dart' as auth;
import 'package:tokoku_app/pages/MainPage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:flutter/foundation.dart';
import 'package:tokoku_app/pages/Models/UserData.dart';
import 'package:tokoku_app/pages/AIChat.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TokoKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: const Color(0xFF3B1F7F),
      ),
      home: const SplashScreen(), // Always start with SplashScreen
      routes: {
        '/login': (context) => const auth.Login(),
        '/utama': (context) => const MainPage(),
        '/ai-chat': (context) => const AIChat(),
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Future<String?> _initialRoute;

  @override
  void initState() {
    super.initState();
    _initialRoute = _checkAuthStatus();
  }

  Future<String?> _checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    debugPrint('SplashScreen: Token from SharedPreferences: $token');

    if (token == null || token.isEmpty) {
      debugPrint('SplashScreen: No token found, redirecting to login');
      return '/login';
    }

    try {
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/user'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));

      debugPrint('SplashScreen: Status Code: ${response.statusCode}');
      debugPrint('SplashScreen: Response body: ${response.body}');

      if (response.statusCode == 200) {
        try {
          final data = json.decode(response.body) as Map<String, dynamic>;
          final userData = UserData.fromJson(data);
          await prefs.setInt('user_id', userData.id);
          await prefs.setString('user_name', userData.name);
          await prefs.setString('user_email', userData.email);
          await prefs.setInt('saldo', userData.saldo.toInt());
          await prefs.setInt('jumlahTransaksi', userData.jumlahTransaksi);
        } catch (e) {
          debugPrint('SplashScreen: Failed parsing user data, continue offline: $e');
        }
        return '/utama';
      }

      // Explicit auth failures: force re-login
      if (response.statusCode == 401 || response.statusCode == 403) {
        debugPrint('SplashScreen: Auth error (${response.statusCode}), clearing session.');
        await prefs.clear();
        return '/login';
      }

      // Other errors (5xx, 4xx non-auth): allow offline mode using saved session
      debugPrint('SplashScreen: Server error ${response.statusCode}, proceeding in offline mode.');
      return '/utama';
    } catch (e) {
      // Network/timeout or other exceptions: do NOT clear session, allow offline
      debugPrint('SplashScreen: Network error, proceeding in offline mode: $e');
      return '/utama';
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _initialRoute,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return const auth.Login(); // Fallback to Login on error
        }

        final route = snapshot.data!;
        if (route == '/login') {
          return const auth.Login();
        } else if (route == '/utama') {
          return const MainPage();
        }
        return const auth.Login(); // Default fallback
      },
    );
  }
}
