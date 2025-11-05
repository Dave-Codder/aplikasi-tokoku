import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class KontakToko extends StatefulWidget {
  const KontakToko({super.key});

  @override
  _KontakTokoState createState() => _KontakTokoState();
}

class _KontakTokoState extends State<KontakToko> {
  bool isLoading = true;
  List<dynamic> contacts = [];

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    try {
      final token = await getToken(); // Ambil token jika diperlukan
      final response = await http.get(
        Uri.parse('$BASE_URL/api/store/contacts'),
        headers: {
          'Authorization': 'Bearer $token', // Hapus jika tidak diperlukan
          'Content-Type': 'application/json',
        },
      );
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}'); // Debugging

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final contactList = data is List ? data : (data['data'] ?? []);
        setState(() {
          contacts = contactList.map((item) {
            return {
              'id': item['id'] ?? 0,
              'name': item['name'] ?? 'Nama Tidak Tersedia',
              'contact': item['contact'] ?? item['phone'] ?? 'Kontak Tidak Tersedia',
              'image_url': item['image_url'] != null ? '$BASE_URL/storage/${item['image_url']}' : 'https://via.placeholder.com/48',
              'created_at': item['created_at'] ?? DateTime.now().toIso8601String(),
            };
          }).toList();
          isLoading = false;
        });
      } else {
        throw Exception('Gagal memuat kontak: Status ${response.statusCode}, Body ${response.body}');
      }
    } catch (e, stackTrace) {
      print('Error fetching contacts: $e\nStackTrace: $stackTrace'); // Debugging lengkap
      setState(() {
        contacts = [];
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat kontak: $e')),
      );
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
          'Kontak Toko',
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : contacts.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada kontak tersedia',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          itemCount: contacts.length,
                          itemBuilder: (context, index) {
                            final contact = contacts[index];
                            final isPhone = RegExp(r'^\+?[0-9]{10,}$').hasMatch(contact['contact'] ?? '');
                            final date = DateTime.parse(contact['created_at'] ?? DateTime.now().toIso8601String());
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Kontak ${contact['name']} dipilih')),
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                    border: Border.all(
                                      color: const Color(0xFF3B2A82).withOpacity(0.1),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(24),
                                              child: Image.network(
                                                contact['image_url'],
                                                width: 48,
                                                height: 48,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error, stackTrace) =>
                                                    const Icon(Icons.person, size: 48, color: Colors.grey),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    contact['name'],
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      color: Color(0xFF27AE60),
                                                      fontWeight: FontWeight.normal,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Tanggal: ${DateFormat('yyyy-MM-dd').format(date)}',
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
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          FaIcon(
                                            isPhone ? FontAwesomeIcons.phone : FontAwesomeIcons.envelope,
                                            size: 18,
                                            color: const Color(0xFF3B2A82),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              contact['contact'],
                                              style: const TextStyle(
                                                fontSize: 16,
                                                color: Colors.black,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}