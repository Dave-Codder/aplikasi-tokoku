import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class PeraturanToko extends StatefulWidget {
  const PeraturanToko({super.key});

  @override
  _PeraturanTokoState createState() => _PeraturanTokoState();
}

class _PeraturanTokoState extends State<PeraturanToko> {
  bool isLoading = true;
  String rulesContent = '';

  @override
  void initState() {
    super.initState();
    _fetchRules();
  }

  Future<void> _fetchRules() async {
    try {
      final token = await getToken(); // Pastikan token tersedia jika API memerlukan autentikasi
      final response = await http.get(
        Uri.parse('$BASE_URL/api/store/rules'),
        headers: {
          'Authorization': 'Bearer $token', // Tambahkan header autentikasi jika diperlukan
          'Content-Type': 'application/json',
        },
      );
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}'); // Debugging

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          rulesContent = data['content'] ?? 'Peraturan toko belum tersedia';
          isLoading = false;
        });
      } else {
        throw Exception('Gagal memuat peraturan: Status ${response.statusCode}, Body ${response.body}');
      }
    } catch (e) {
      print('Error fetching rules: $e'); // Debugging
      setState(() {
        rulesContent = 'Gagal memuat peraturan: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B2A82),
        leading: IconButton(
          icon: const FaIcon(
            FontAwesomeIcons.arrowLeft,
            color: Colors.white,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Peraturan Toko',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.white),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          rulesContent,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.normal,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}