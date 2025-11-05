import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/Models/region.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:tokoku_app/pages/Profil.dart';

class TambahAlamat extends StatefulWidget {
  const TambahAlamat({Key? key}) : super(key: key);

  @override
  State<TambahAlamat> createState() => _TambahAlamatState();
}

class _TambahAlamatState extends State<TambahAlamat> {
  final TextEditingController kodePosController = TextEditingController();
  final TextEditingController alamatController = TextEditingController();
  final TextEditingController namaController = TextEditingController();
  final TextEditingController noTelpController = TextEditingController();

  String? provinsi;
  String? kota;
  String? kecamatan;
  String? kelurahan;
  bool utama = false;

  List<Region> regions = [];
  List<Regency> regencies = [];
  List<District> districts = [];
  List<Village> villages = [];

  bool isLoading = false;
  bool regionError = false;

  @override
  void initState() {
    super.initState();
    _fetchUserInfo(); // Fetch user data first
    _fetchAllRegions();
  }

  Future<void> _fetchUserInfo() async {
    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse(
              '$BASE_URL/api/user/info', // Changed to /api/user/info
            ),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        setState(() {
          namaController.text =
              jsonData['name'] ?? ''; // Matches the API response
          noTelpController.text =
              jsonData['phone'] ?? ''; // Matches the API response
        });
      } else {
        setState(() {
          namaController.text = '';
          noTelpController.text = '';
        });
        throw Exception(
          'Gagal memuat data pengguna: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      setState(() {
        namaController.text = '';
        noTelpController.text = '';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat data pengguna: $e')));
    }
  }

  Future<void> _fetchAllRegions() async {
    setState(() {
      isLoading = true;
      regionError = false;
    });

    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/regions'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] is! List) {
          throw Exception('Invalid JSON data: Expected a list in "data"');
        }
        setState(() {
          regions =
              (jsonData['data'] as List)
                  .map((json) => Region.fromJson(json as Map<String, dynamic>))
                  .toList();
          // if (regions.isNotEmpty && provinsi == null) {
          //   provinsi = regions[0].name;
          // }
          isLoading = false;
        });
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal memuat provinsi',
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        regionError = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat provinsi: $e')));
    }
  }

  Future<void> _loadRegencies(String provinceId) async {
    setState(() {
      isLoading = true;
      regencies.clear();
      kota = null;
      districts.clear();
      kecamatan = null;
      villages.clear();
      kelurahan = null;
    });

    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/regions/$provinceId/regencies'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] is! List) {
          throw Exception('Data harus berupa list');
        }
        setState(() {
          regencies =
              (jsonData['data'] as List)
                  .map((json) => Regency.fromJson(json as Map<String, dynamic>))
                  .toList();
          if (regencies.isNotEmpty) {
            kota = regencies[0].name;
            _loadDistricts(regencies[0].id);
          }
          isLoading = false;
        });
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal memuat kota',
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        regionError = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat kota: $e')));
    }
  }

  Future<void> _loadDistricts(String regencyId) async {
    setState(() {
      isLoading = true;
      districts.clear();
      kecamatan = null;
      villages.clear();
      kelurahan = null;
    });

    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/regions/regencies/$regencyId/districts'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] is! List) {
          throw Exception('Data harus berupa list');
        }
        setState(() {
          districts =
              (jsonData['data'] as List)
                  .map(
                    (json) => District.fromJson(json as Map<String, dynamic>),
                  )
                  .toList();
          if (districts.isNotEmpty) {
            kecamatan = districts[0].name;
            _loadVillages(districts[0].id);
          }
          isLoading = false;
        });
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal memuat kecamatan',
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        regionError = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat kecamatan: $e')));
    }
  }

  Future<void> _loadVillages(String districtId) async {
    setState(() {
      isLoading = true;
      villages.clear();
      kelurahan = null;
    });

    try {
      final token = await getToken();
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/regions/districts/$districtId/villages'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] is! List) {
          throw Exception('Format data tidak valid: Harus berupa list');
        }
        setState(() {
          villages =
              (jsonData['data'] as List)
                  .map((json) => Village.fromJson(json))
                  .toList();
          if (villages.isNotEmpty) {
            kelurahan = villages[0].name;
          }
          isLoading = false;
        });
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal memuat kelurahan',
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        regionError = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat kelurahan: $e')));
    }
  }

  Future<void> _saveAddress() async {
    if (namaController.text.isEmpty ||
        noTelpController.text.isEmpty ||
        alamatController.text.isEmpty ||
        provinsi == null ||
        kota == null ||
        kecamatan == null ||
        kelurahan == null ||
        kodePosController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Harap isi semua kolom')));
      return;
    }

    setState(() => isLoading = true);
    try {
      final token = await getToken();
      final response = await http
          .post(
            Uri.parse('$BASE_URL/api/address'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'nama_penerima': namaController.text,
              'telepon': noTelpController.text,
              'alamat': alamatController.text,
              'provinsi': provinsi,
              'kota': kota,
              'kecamatan': kecamatan,
              'kelurahan': kelurahan,
              'kode_pos': kodePosController.text,
              'utama': utama,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alamat berhasil disimpan')),
        );
        Navigator.pop(context);
      } else {
        throw Exception(
          jsonDecode(response.body)['error'] ?? 'Gagal menyimpan alamat',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan alamat: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  InputDecoration _buildInputDecoration(String label, IconData prefixIcon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey, fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Profil.primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.red, width: 2),
      ),
      prefixIcon: Padding(
        padding: const EdgeInsets.all(12),
        child: FaIcon(prefixIcon, color: Profil.primaryColor, size: 20),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 50, minHeight: 50),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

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
          'Tambah Alamat',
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
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tambah Alamat Baru',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Profil.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: namaController,
                      decoration: _buildInputDecoration(
                        'Nama Lengkap',
                        FontAwesomeIcons.user,
                      ),
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: noTelpController,
                      decoration: _buildInputDecoration(
                        'Nomor Telepon',
                        FontAwesomeIcons.phone,
                      ),
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: provinsi,
                      decoration: _buildInputDecoration(
                        'Provinsi',
                        FontAwesomeIcons.globe,
                      ),
                      hint: const Text(
                        'Pilih Provinsi',
                        style: TextStyle(color: Colors.grey),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text(
                            'Pilih Provinsi',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        ...regions.map(
                          (region) => DropdownMenuItem<String>(
                            value: region.name,
                            child: Text(region.name),
                          ),
                        ),
                      ],
                      onChanged:
                          regionError
                              ? null
                              : (value) {
                                setState(() {
                                  provinsi = value;
                                  regencies.clear();
                                  kota = null;
                                  districts.clear();
                                  kecamatan = null;
                                  villages.clear();
                                  kelurahan = null;
                                });
                                if (value != null) {
                                  final region = regions.firstWhere(
                                    (r) => r.name == value,
                                  );
                                  _loadRegencies(region.id);
                                }
                              },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: kota,
                      decoration: _buildInputDecoration(
                        'Kota',
                        FontAwesomeIcons.city,
                      ),
                      hint: const Text(
                        'Pilih Kota',
                        style: TextStyle(color: Colors.grey),
                      ),
                      items:
                          regencies
                              .map(
                                (reg) => DropdownMenuItem<String>(
                                  value: reg.name,
                                  child: Text(reg.name),
                                ),
                              )
                              .toList(),
                      onChanged:
                          regionError
                              ? null
                              : (value) {
                                setState(() {
                                  kota = value;
                                  districts.clear();
                                  kecamatan = null;
                                  villages.clear();
                                  kelurahan = null;
                                });
                                if (value != null) {
                                  final regency = regencies.firstWhere(
                                    (r) => r.name == value,
                                  );
                                  _loadDistricts(regency.id);
                                }
                              },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: kecamatan,
                      decoration: _buildInputDecoration(
                        'Kecamatan',
                        FontAwesomeIcons.mapMarkerAlt,
                      ),
                      hint: const Text(
                        'Pilih Kecamatan',
                        style: TextStyle(color: Colors.grey),
                      ),
                      items:
                          districts
                              .map(
                                (dis) => DropdownMenuItem<String>(
                                  value: dis.name,
                                  child: Text(dis.name),
                                ),
                              )
                              .toList(),
                      onChanged:
                          regionError
                              ? null
                              : (value) {
                                setState(() {
                                  kecamatan = value;
                                  villages.clear();
                                  kelurahan = null;
                                });
                                if (value != null) {
                                  final district = districts.firstWhere(
                                    (d) => d.name == value,
                                  );
                                  _loadVillages(district.id);
                                }
                              },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: kelurahan,
                      decoration: _buildInputDecoration(
                        'Kelurahan',
                        FontAwesomeIcons.mapPin,
                      ),
                      hint: const Text(
                        'Pilih Kelurahan',
                        style: TextStyle(color: Colors.grey),
                      ),
                      items:
                          villages
                              .map(
                                (vil) => DropdownMenuItem<String>(
                                  value: vil.name,
                                  child: Text(vil.name),
                                ),
                              )
                              .toList(),
                      onChanged:
                          regionError
                              ? null
                              : (value) => setState(() => kelurahan = value),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: kodePosController,
                      decoration: _buildInputDecoration(
                        'Kode Pos',
                        FontAwesomeIcons.hashtag,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: alamatController,
                      maxLines: 3,
                      decoration: _buildInputDecoration(
                        'Alamat Lengkap',
                        FontAwesomeIcons.addressCard,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Checkbox(
                          value: utama,
                          onChanged:
                              (value) => setState(() => utama = value ?? false),
                        ),
                        const Text(
                          'Jadikan Alamat Utama',
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Profil.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: isLoading ? null : _saveAddress,
                        child:
                            isLoading
                                ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                                : const Text(
                                  'Simpan Alamat',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                      ),
                    ),
                  ],
                ),
              ),
    );
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      hintText: hintText,
      hintStyle: const TextStyle(color: Colors.grey),
    );
  }

  @override
  void dispose() {
    kodePosController.dispose();
    alamatController.dispose();
    namaController.dispose();
    noTelpController.dispose();
    super.dispose();
  }
}
