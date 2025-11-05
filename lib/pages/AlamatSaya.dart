import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:tokoku_app/pages/TambahAlamat.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class AlamatSaya extends StatefulWidget {
  const AlamatSaya({Key? key}) : super(key: key);

  @override
  _AlamatSayaState createState() => _AlamatSayaState();
}

class _AlamatSayaState extends State<AlamatSaya> {
  List<dynamic> addresses = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchAddresses();
  }

  Future<void> _fetchAddresses() async {
    setState(() => isLoading = true);
    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/addresses'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        setState(() {
          addresses = jsonData['data'];
          isLoading = false;
        });
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal memuat alamat',
        );
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat alamat: $e')));
    }
  }

  Future<void> _deleteAddress(int id) async {
    try {
      final token = await getToken();
      final response = await http
          .delete(
            Uri.parse('$BASE_URL/api/addresses/$id'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200 || response.statusCode == 204) {
        setState(() {
          addresses.removeWhere((address) => address['id'] == id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alamat berhasil dihapus')),
        );
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal menghapus alamat',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus alamat: $e')));
    }
  }

  Future<void> _setPrimaryAddress(int id) async {
    try {
      final token = await getToken();
      // Remove unset call since it failed
      final response = await http
          .patch(
            Uri.parse('$BASE_URL/api/addresses/$id'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'utama': 1}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        await _fetchAddresses(); // Refresh local list
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alamat berhasil dijadikan utama')),
        );
        // Notify parent to refresh without popping immediately
        // Use a callback or rely on existing navigation refresh
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal mengatur alamat utama',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengatur alamat utama: $e')),
      );
    }
  }

  void _selectAddress(Map<String, dynamic> address) {
    Navigator.pop(context, address); // Return the selected address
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
          'Alamat Saya',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : addresses.isEmpty
              ? const Center(child: Text('Belum ada alamat tersimpan'))
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: addresses.length,
                itemBuilder: (context, index) {
                  final address = addresses[index];
                  return GestureDetector(
                    onTap: () => _selectAddress(address), // Select on tap
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Informasi Lokasi',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'sans',
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${address['alamat']}, ${address['kelurahan']}, ${address['kecamatan']}, ${address['kota']}, ${address['provinsi']} - ${address['kode_pos']}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontFamily: 'sans',
                              color: Colors.grey,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Informasi Kontak',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'sans',
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${address['nama_penerima']} (${address['telepon']})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontFamily: 'sans',
                              color: Colors.grey,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (address['utama'] == 1)
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {},
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF5A7D2A),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Alamat Utama Pengiriman',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontFamily: 'sans',
                                        color: Colors.white,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                )
                              else
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder:
                                            (context) => AlertDialog(
                                              title: const Text(
                                                'Jadikan Alamat Utama',
                                              ),
                                              content: const Text(
                                                'Apakah Anda yakin ingin menjadikan alamat ini sebagai alamat utama?',
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed:
                                                      () => Navigator.pop(
                                                        context,
                                                      ),
                                                  child: const Text('Batal'),
                                                ),
                                                TextButton(
                                                  onPressed: () {
                                                    Navigator.pop(context);
                                                    _setPrimaryAddress(
                                                      address['id'],
                                                    );
                                                  },
                                                  child: const Text('Ya'),
                                                ),
                                              ],
                                            ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF3B2F81),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Text(
                                      'Jadikan Utama',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontFamily: 'sans',
                                        color: Colors.white,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder:
                                        (context) => AlertDialog(
                                          title: const Text('Hapus Alamat'),
                                          content: const Text(
                                            'Apakah Anda yakin ingin menghapus alamat ini?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed:
                                                  () => Navigator.pop(context),
                                              child: const Text('Batal'),
                                            ),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.pop(context);
                                                _deleteAddress(address['id']);
                                              },
                                              child: const Text('Hapus'),
                                            ),
                                          ],
                                        ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const FaIcon(
                                  FontAwesomeIcons.trash,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TambahAlamat()),
          ).then((_) => _fetchAddresses());
        },
        backgroundColor: const Color(0xFF3B2F81),
        child: const Icon(Icons.add, size: 30, color: Colors.white),
      ),
    );
  }
}
