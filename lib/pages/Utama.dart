import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:tokoku_app/pages/Models/UserData.dart';
import 'package:tokoku_app/pages/Transaksi.dart';
import 'package:tokoku_app/pages/Auth/Login.dart' as auth;
import 'package:tokoku_app/pages/Produk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/Profil.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:tokoku_app/pages/AIChat.dart';

class Utama extends StatefulWidget {
  const Utama({Key? key}) : super(key: key);

  @override
  State<Utama> createState() => _UtamaState();
}

class _UtamaState extends State<Utama> with AutomaticKeepAliveClientMixin {
  late Future<Map<String, dynamic>> _initialDataFuture;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initialDataFuture = _loadInitialData();
  }

  Future<Map<String, dynamic>> _loadInitialData() async {
    try {
      final userData = await fetchUserData();
      if (userData == null) {
        return {'userData': null, 'orders': [], 'adminInfo': null};
      }
      final results = await Future.wait([
        fetchUserOrders(userData.id),
        fetchLatestInformation(),
      ]);
      return {
        'userData': userData,
        'orders': results[0],
        'adminInfo': results[1],
      };
    } catch (e) {
      debugPrint("Error loading initial data: $e");
      return {'userData': null, 'orders': [], 'adminInfo': null};
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<Map<String, dynamic>>(
      future: _initialDataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError ||
            snapshot.data == null ||
            snapshot.data!['userData'] == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => const auth.Login(),
                transitionsBuilder:
                    (_, animation, __, child) =>
                        FadeTransition(opacity: animation, child: child),
                transitionDuration: const Duration(milliseconds: 300),
              ),
            );
          });
          return const Center(child: CircularProgressIndicator());
        }

        final initialData = snapshot.data!;
        final userData = initialData['userData'] as UserData;
        final orders = initialData['orders'] as List<dynamic>;
        final information = initialData['adminInfo'] as AdminInformation?;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _cardContainer(
                title: 'Informasi Akun',
                children: [
                  Text(
                    'Halo, ${userData.name}!',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _overviewCard(
                          'Saldo',
                          NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp. ',
                            decimalDigits: 0,
                          ).format(userData.saldo),
                          const Color(0xFF4CAF50),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _overviewCard(
                          'Transaksi',
                          orders.length.toString(),
                          const Color(0xFF6B7ED9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _cardContainer(
                title: "Pintasan Menu",
                children: [
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.5,
                    children: [
                      _menuShortcut(
                        label: "Lihat Produk",
                        icon: Icons.shopping_bag,
                        color: const Color(0xFF3f2179),
                        targetPage: Produk(),
                      ),
                      _menuShortcut(
                        label: "Riwayat Transaksi",
                        icon: Icons.history,
                        color: const Color(0xFF6B7ED9),
                        targetPage: Transaksi(),
                      ),
                      _menuShortcut(
                        label: "Cek Profil",
                        icon: Icons.person,
                        color: const Color(0xFF4CAF50),
                        targetPage: Profil(),
                      ),
                      _menuShortcut(
                        label: "AI Chat",
                        icon: Icons.chat_bubble,
                        color: const Color(0xFFFF9800),
                        targetPage: AIChat(),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _cardContainer(
                title: 'Informasi TokoKu',
                children:
                    information == null
                        ? [
                          const SizedBox(
                            width: double.infinity,
                            child: Text(
                              'Tidak ada informasi terbaru',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ]
                        : [
                          SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  information.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  information.message,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Diperbarui: ${DateFormat('dd-MMM-yyyy HH:mm').format(information.updatedAt.toLocal())}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cardContainer({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _overviewCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuShortcut({
    required String label,
    required IconData icon,
    required Color color,
    required Widget targetPage,
  }) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => targetPage),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminInformation {
  final int id;
  final String title;
  final String message;
  final DateTime updatedAt;

  AdminInformation({
    required this.id,
    required this.title,
    required this.message,
    required this.updatedAt,
  });

  factory AdminInformation.fromJson(Map<String, dynamic> json) {
    return AdminInformation(
      id: json['id'] as int,
      title: json['title'] as String,
      message: json['message'] as String,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

Future<UserData?> fetchUserData() async {
  final timestamp =
      DateTime.now()
          .millisecondsSinceEpoch; // Updated to current time: 07:50 PM WIB, July 26, 2025
  final uri = Uri.parse('$BASE_URL/api/user/info?t=$timestamp');
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    debugPrint('fetchUserData() dipanggil');
    debugPrint('Token dari SharedPreferences: $token');

    if (token == null || token.isEmpty) {
      debugPrint('Token tidak ditemukan, mengarahkan ke login');
      throw Exception('Token tidak ditemukan. Mengarahkan ke login.');
    }

    final response = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'Cache-Control': 'no-cache',
      },
    );

    debugPrint('Status Code: ${response.statusCode}');
    debugPrint('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final userData = UserData.fromJson(data);

      await prefs.setInt('user_id', userData.id);
      await prefs.setString('user_name', userData.name);
      await prefs.setString('user_email', userData.email);
      await prefs.setInt('saldo', userData.saldo.toInt());
      await prefs.setInt('jumlahTransaksi', userData.jumlahTransaksi);

      return userData;
    } else {
      debugPrint('Gagal mengambil user info: ${response.statusCode}');
      await prefs.clear(); // Clear invalid session
      return null;
    }
  } catch (e) {
    debugPrint('Exception fetching user data: $e');
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clear on error
    return null;
  }
}

Future<List<dynamic>> fetchUserOrders(int userId) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  if (token == null) throw Exception('No token found');

  final response = await http.get(
    Uri.parse('$BASE_URL/api/orders/user/$userId'),
    headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
  );

  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  } else {
    print('Gagal memuat orders: ${response.statusCode} - ${response.body}');
    throw Exception('Failed to load orders: ${response.statusCode}');
  }
}

Future<AdminInformation?> fetchLatestInformation() async {
  final uri = Uri.parse('$BASE_URL/api/informations/latest');
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan.');
    }

    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    );
    debugPrint('Status Code: ${response.statusCode}');
    debugPrint('Response body: ${response.body}');

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return AdminInformation.fromJson(data);
    } else if (response.statusCode == 404) {
      return null; // Tidak ada informasi
    } else {
      throw Exception('Gagal mengambil informasi: ${response.statusCode}');
    }
  } catch (e) {
    debugPrint('Error fetching latest information: $e');
    return null;
  }
}
