import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/Auth/Login.dart' as auth;
import 'package:tokoku_app/pages/Auth/Login.dart';
import 'package:tokoku_app/pages/Models/UserData.dart';
import 'package:tokoku_app/pages/Tentang.dart';
import 'package:tokoku_app/pages/AlamatSaya.dart';
import 'package:tokoku_app/pages/FavoritSaya.dart';
import 'package:tokoku_app/pages/InformasiAkun.dart';
import 'package:tokoku_app/pages/KontakToko.dart';
import 'package:tokoku_app/pages/PeraturanToko.dart';
import 'package:tokoku_app/pages/RiwayatSaldo&TopUp.dart';
import 'package:tokoku_app/pages/TanyaBarang.dart' as tanyabarang;
// Notifikasi, Pesan, KeranjangBelanja, AIChat were used in AppBar actions; AppBar moved to MainPage
import 'package:tokoku_app/pages/TopUp.dart';
// import 'package:tokoku_app/pages/Transaksi.dart';
// import 'package:tokoku_app/pages/Utama.dart';
// import 'package:tokoku_app/pages/Produk.dart';
import 'package:intl/intl.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'dart:convert';

class Profil extends StatelessWidget {
  const Profil({Key? key}) : super(key: key);

  static const Color primaryColor = Color(0xFF3f2179);
  static const Color accentColor = Color(0xFF9A8DBF);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            children: [
              StatsCard(),
              Expanded(child: BodySection()),
            ],
          ),
        ),
      ),
    );
  }
}

class BodySection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle('Akun Saya'),
          _MenuItem(
            icon: FontAwesomeIcons.lock,
            label: 'Informasi Akun',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InformasiAkun()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.mapMarkerAlt,
            label: 'Alamat Saya',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AlamatSaya()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.heart,
            label: 'Favorit Saya',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FavoritSaya()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.commentAlt,
            label: 'Tanya Barang',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (_) => tanyabarang.TanyaBarang(
                        userName: '',
                        messageContext: null,
                        chatId: null,
                      ),
                ),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.handHoldingUsd,
            label: 'Riwayat Saldo & TopUp',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatSaldo()),
              );
            },
          ),
          const SizedBox(height: 24),
          _SectionTitle('Lainnya'),
          _MenuItem(
            icon: FontAwesomeIcons.listUl,
            label: 'Peraturan Toko',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PeraturanToko()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.envelope,
            label: 'Kontak Toko',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KontakToko()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.questionCircle,
            label: 'Tentang',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Tentang()),
              );
            },
          ),
          _MenuItem(
            icon: FontAwesomeIcons.signOutAlt,
            label: 'Logout',
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const auth.Login()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 24),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          fontFamily: 'sans',
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: FaIcon(icon, color: const Color(0xFF3B2A82), size: 20),
      title: Text(
        label,
        style: const TextStyle(fontSize: 15, fontFamily: 'sans'),
      ),
      onTap: onTap,
    );
  }
}

class StatsCard extends StatefulWidget {
  @override
  _StatsCardState createState() => _StatsCardState();
}

class _StatsCardState extends State<StatsCard> {
  Future<UserData> fetchUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    print('Token yang diperiksa: $token'); // Debugging token

    if (token == null || token.isEmpty) {
      print('Token tidak ditemukan, mengarahkan ke login');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Login()),
      );
      throw Exception('Token tidak ditemukan. Mengarahkan ke login.');
    }

    final response = await http.get(
      Uri.parse('$BASE_URL/api/user/info'),
      headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      },
    );

    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}'); // Debugging respons

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return UserData.fromJson(data);
    } else {
      print('Gagal mengambil data: ${response.statusCode} - ${response.body}');
      await prefs.clear(); // Clear invalid session
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
      );
      throw Exception('Gagal mengambil user info: ${response.statusCode}');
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
      ),
      child: FutureBuilder<UserData>(
        future: fetchUserData(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (userSnapshot.hasError) {
            return const Center(child: Text('Error: Redirecting to login...'));
          }
          if (!userSnapshot.hasData) {
            return const Center(child: Text('No user data available'));
          }

          final userData = userSnapshot.data!;
          return FutureBuilder<List<dynamic>>(
            future: fetchUserOrders(userData.id),
            builder: (context, orderSnapshot) {
              if (orderSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (orderSnapshot.hasError) {
                return Center(child: Text('Error: ${orderSnapshot.error}'));
              }
              if (!orderSnapshot.hasData) {
                return const Center(child: Text('No orders available'));
              }

              final orders = orderSnapshot.data!;
              final saldo = NumberFormat.currency(
                locale: 'id_ID',
                symbol: 'Rp. ',
                decimalDigits: 0,
              ).format(userData.saldo);
              final transactionCount = orders.length.toString();
              final shippedCount =
                  orders
                      .where((order) => order['status'] == 'shipped')
                      .length
                      .toString();

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem(label: 'Transaksi', value: transactionCount),
                      _StatItem(label: 'Saldo', value: saldo),
                      _StatItem(label: 'Dikirim', value: shippedCount),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.pink),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      icon: const FaIcon(
                        FontAwesomeIcons.syncAlt,
                        color: Colors.pink,
                        size: 16,
                      ),
                      label: const Text(
                        'Top Up',
                        style: TextStyle(color: Colors.pink, fontSize: 14),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TopUp()),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF3f2686), fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF3f2179),
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
