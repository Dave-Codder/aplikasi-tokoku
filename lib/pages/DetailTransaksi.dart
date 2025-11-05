import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:tokoku_app/pages/AlamatSaya.dart';
import 'package:tokoku_app/pages/PesananBerhasil.dart';
import 'package:tokoku_app/pages/TambahAlamat.dart';
import 'package:tokoku_app/pages/Models/Transaksi.dart';
import 'package:tokoku_app/pages/Models/cart.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

class DetailTransaksi extends StatefulWidget {
  final List<CartItem> produk;

  const DetailTransaksi({Key? key, required this.produk}) : super(key: key);

  @override
  _DetailTransaksiState createState() => _DetailTransaksiState();
}

class _DetailTransaksiState extends State<DetailTransaksi> {
  Map<int, int> _quantities = {};
  int paymentMethod = 0;
  Map<int, String> _selectedCouriers = {};
  Map<String, dynamic>? selectedAddress;
  double userSaldo = 0.0;
  bool isLoading = true;
  List<Map<String, dynamic>> couriers = [];
  String? userName;
  String? selectedBank;
  String? selectedEwallet;
  final ImagePicker _picker = ImagePicker();
  XFile? _proof;

  List<Map<String, dynamic>> bankAccounts = [];
  List<Map<String, dynamic>> eWallets = [];

  @override
  void initState() {
    super.initState();
    for (var item in widget.produk) {
      _quantities[item.productId] = item.quantity;
      try {
        final courierIds = jsonDecode(item.product.jenisPengiriman);
        _selectedCouriers[item.productId] =
            courierIds.isNotEmpty ? courierIds[0].toString() : '';
      } catch (e) {
        print(
          'Error parsing jenis_pengiriman for product ${item.productId}: $e',
        );
        _selectedCouriers[item.productId] = '';
      }
    }
    _fetchUserData()
        .then((_) => _fetchCouriers())
        .then((_) => _fetchPaymentMethods());
  }

  Future<void> _fetchUserData() async {
    final token = await getToken();
    try {
      final userResponse = await http
          .get(
            Uri.parse(
              '$BASE_URL/api/user/info',
            ), // Pastikan endpoint ini mengembalikan saldo
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (userResponse.statusCode == 200) {
        final userData = jsonDecode(userResponse.body);
        setState(() {
          userSaldo =
              double.tryParse(
                userData['saldo'].toString().replaceAll(',', ''),
              ) ??
              0.0; // Konversi aman
          userName = userData['name'];
        });
      } else {
        throw Exception(
          'Gagal mengambil data user: ${userResponse.statusCode}',
        );
      }

      final addressResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/addresses?utama=1'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (addressResponse.statusCode == 200) {
        final addressData = jsonDecode(addressResponse.body);
        if (addressData['data'].isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Silakan tambahkan alamat utama terlebih dahulu'),
            ),
          );
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TambahAlamat()),
          );
        }
        if (addressData['data'] is List && addressData['data'].isNotEmpty) {
          setState(() {
            selectedAddress = addressData['data'].firstWhere(
              (addr) => addr['utama'] == 1,
              orElse: () => null,
            );
          });
        }
      }
    } catch (e) {
      print('Error fetching user data: $e');
      setState(() {
        userSaldo = 0.0; // Fallback jika gagal
      });
    }
  }

  Future<void> _fetchCouriers() async {
    final token = await getToken();
    try {
      final courierResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/couriers'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (courierResponse.statusCode == 200) {
        final courierData = jsonDecode(courierResponse.body)['data'];
        setState(() {
          couriers =
              List<Map<String, dynamic>>.from(courierData)
                  .where((c) => c.containsKey('id') && c.containsKey('ongkir'))
                  .toList();
        });
      } else {
        couriers = [
          {'id': 1, 'nama': 'JNE', 'ongkir': 10000},
          {'id': 2, 'nama': 'POS', 'ongkir': 8000},
          {'id': 3, 'nama': 'TIKI', 'ongkir': 9000},
          {'id': 4, 'nama': 'Reguler', 'ongkir': 12000},
        ];
      }

      for (var item in widget.produk) {
        List<dynamic> courierIds = [];
        try {
          courierIds = jsonDecode(item.product.jenisPengiriman);
          final productCouriers =
              couriers
                  .where((c) => courierIds.contains(c['id'].toString()))
                  .toList();

          setState(() {
            _selectedCouriers[item.productId] =
                productCouriers.isNotEmpty
                    ? productCouriers[0]['nama']
                    : couriers.isNotEmpty
                    ? couriers[0]['nama']
                    : 'JNE';
          });

          debugPrint(
            'Product ${item.product.namaProduk}, Courier IDs: $courierIds, Available Couriers: $productCouriers',
          );
        } catch (e) {
          debugPrint(
            'Error processing couriers for product ${item.productId}: $e',
          );
          setState(() {
            _selectedCouriers[item.productId] =
                couriers.isNotEmpty ? couriers[0]['nama'] : 'JNE';
          });
        }
      }
    } catch (e) {
      print('Error fetching couriers: $e');
      setState(() {
        couriers = [
          {'id': 1, 'nama': 'JNE', 'ongkir': 10000},
          {'id': 2, 'nama': 'POS', 'ongkir': 8000},
          {'id': 3, 'nama': 'TIKI', 'ongkir': 9000},
          {'id': 4, 'nama': 'Reguler', 'ongkir': 12000},
        ];
        for (var item in widget.produk) {
          _selectedCouriers[item.productId] ??= couriers[0]['nama'];
        }
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchPaymentMethods() async {
    final token = await getToken();
    try {
      final bankResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/banks'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      print('Bank response status: ${bankResponse.statusCode}');
      print('Bank response body: ${bankResponse.body}');

      if (bankResponse.statusCode == 200) {
        final bankData = jsonDecode(bankResponse.body)['data'];
        print('Bank data: $bankData');
        setState(() {
          bankAccounts = List<Map<String, dynamic>>.from(
            bankData.map(
              (bank) => {
                'name': bank['name'],
                'account': bank['account_number'],
              },
            ),
          );
        });
      }

      final ewalletResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/ewallets'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      print('E-wallet response status: ${ewalletResponse.statusCode}');
      print('E-wallet response body: ${ewalletResponse.body}');

      if (ewalletResponse.statusCode == 200) {
        final ewalletData = jsonDecode(ewalletResponse.body)['data'];
        print('E-wallet data: $ewalletData');
        setState(() {
          eWallets = List<Map<String, dynamic>>.from(
            ewalletData.map(
              (ewallet) => {
                'name': ewallet['name'],
                'account': ewallet['phone_number'],
              },
            ),
          );
        });
      }
    } catch (e) {
      print('Error fetching payment methods: $e');
    }
  }

  String _getCourierNameFromId(String id) {
    final courier = couriers.firstWhere(
      (c) => c['id'].toString() == id,
      orElse: () => {'nama': 'JNE', 'ongkir': 10000},
    );
    return courier['nama'];
  }

  void _incrementQty(int productId, int stok) {
    setState(() {
      final currentQty = _quantities[productId] ?? 1;
      if (currentQty < stok) {
        _quantities[productId] = currentQty + 1;
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Stok tidak mencukupi')));
      }
    });
  }

  void _decrementQty(int productId) {
    setState(() {
      final currentQty = _quantities[productId] ?? 1;
      if (currentQty > 1) {
        _quantities[productId] = currentQty - 1;
      }
    });
  }

  String _generateNoResi(String courier) {
    final date = DateFormat('yyyyMMdd').format(DateTime.now());
    final random = const Uuid().v4().substring(0, 6).toUpperCase();
    return '$courier-$date-$random';
  }

  int get subtotal {
    return widget.produk.fold(
      0,
      (sum, item) =>
          sum +
          (item.product.harga * (_quantities[item.productId] ?? item.quantity))
              .toInt(),
    );
  }

  int _getOngkir(String courier) {
    final courierData = couriers.firstWhere(
      (c) => c['nama'] == courier,
      orElse: () => {'ongkir': 10000},
    );
    return (courierData['ongkir'] as num?)?.toInt() ?? 10000;
  }

  int get totalOngkir {
    return widget.produk.fold(
      0,
      (sum, item) =>
          sum + _getOngkir(_selectedCouriers[item.productId] ?? 'JNE'),
    );
  }

  int get totalBayar => subtotal + totalOngkir;

  bool get isFormValid =>
      selectedAddress != null &&
      selectedAddress!.isNotEmpty &&
      widget.produk.every(
        (item) => _selectedCouriers[item.productId] != null,
      ) &&
      couriers.isNotEmpty &&
      (paymentMethod != 1 || (selectedBank != null && _proof != null)) &&
      (paymentMethod != 2 || (selectedEwallet != null && _proof != null));

  bool get isSaldoCukup => paymentMethod == 0 ? userSaldo >= totalBayar : true;

  Future<void> _submitOrder() async {
    final token = await getToken();
    final userId = await getUserId();

    if (token == null || userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Token atau ID pengguna tidak valid. Silakan login ulang.',
          ),
        ),
      );
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    // Validasi stok
    for (var item in widget.produk) {
      final qty = _quantities[item.productId] ?? item.quantity;
      if (qty > item.product.stok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stok tidak mencukupi untuk ${item.product.namaProduk}',
            ),
          ),
        );
        return;
      }
    }

    try {
      final response = await http
          .post(
            Uri.parse('$BASE_URL/api/orders'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'alamat_pengiriman':
                  selectedAddress != null
                      ? '${selectedAddress!['alamat'] ?? ''}, ${selectedAddress!['kelurahan'] ?? ''}, ${selectedAddress!['kecamatan'] ?? ''}, ${selectedAddress!['kota'] ?? ''}, ${selectedAddress!['provinsi'] ?? ''}, ${selectedAddress!['kode_pos'] ?? ''}'
                      : 'Alamat belum dipilih',
              'metode_pembayaran':
                  paymentMethod == 0
                      ? 'Saldo'
                      : paymentMethod == 1
                      ? 'Transfer Bank'
                      : paymentMethod == 2
                      ? 'E-wallet'
                      : 'COD',
              'kurir':
                  _selectedCouriers.values.isNotEmpty
                      ? _selectedCouriers.values.join(', ')
                      : 'Kurir belum dipilih',
              'items':
                  widget.produk.map((item) {
                    final selectedCourierName =
                        _selectedCouriers[item.productId] ?? 'JNE';
                    final selectedCourier = couriers.firstWhere(
                      (c) => c['nama'] == selectedCourierName,
                      orElse: () => {'id': 1, 'nama': 'JNE', 'ongkir': 10000},
                    );
                    return {
                      'product_id': item.productId,
                      'qty': _quantities[item.productId] ?? item.quantity,
                      'harga': item.product.harga,
                      'kurir_id': selectedCourier['id'],
                      'ongkir': selectedCourier['ongkir'],
                    };
                  }).toList(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        final orderId = responseData['order_id'];
        final nomorPembayaran =
            responseData['nomor_pembayaran'] ?? 'ORD-$orderId';

        final transaksiList =
            widget.produk.map((item) {
              final qty = _quantities[item.productId] ?? item.quantity;
              final imageUrl =
                  item.product.gambar.isNotEmpty ? item.product.gambar[0] : '';
              final courier = _selectedCouriers[item.productId] ?? 'JNE';
              return TransaksiModel(
                namaProduk: item.product.namaProduk,
                harga: item.product.harga.toInt(),
                quantity: qty,
                gambar: imageUrl,
                total: (item.product.harga * qty + _getOngkir(courier)).toInt(),
                metodePembayaran:
                    paymentMethod == 0
                        ? 'Saldo ${userName ?? 'User'}'
                        : paymentMethod == 1
                        ? 'Transfer Bank ($selectedBank)'
                        : paymentMethod == 2
                        ? 'E-wallet ($selectedEwallet)'
                        : 'COD',
                alamat:
                    selectedAddress != null
                        ? '${selectedAddress!['alamat'] ?? ''}, ${selectedAddress!['kelurahan'] ?? ''}, ${selectedAddress!['kecamatan'] ?? ''}, ${selectedAddress!['kota'] ?? ''}, ${selectedAddress!['provinsi'] ?? ''}, ${selectedAddress!['kode_pos'] ?? ''}'
                        : 'Alamat belum dipilih',
                kurir: '$courier - Estimasi 2-3 hari',
                nomorPembayaran: nomorPembayaran,
                statusPembayaran: 'pending',
                statusPengiriman: 'ready',
                productId: item.productId,
              );
            }).toList();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PesananBerhasil(daftarProduk: transaksiList),
          ),
        );
      } else if (response.statusCode == 500) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Gagal membuat pesanan. Silakan coba lagi atau hubungi admin.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat pesanan: ${response.body}')),
        );
      }
    } catch (e) {
      print(
        'Sending request with data: ${jsonEncode({
          'alamat_pengiriman': selectedAddress != null ? '${selectedAddress!['alamat'] ?? ''}, ${selectedAddress!['kelurahan'] ?? ''}, ${selectedAddress!['kecamatan'] ?? ''}, ${selectedAddress!['kota'] ?? ''}, ${selectedAddress!['provinsi'] ?? ''}, ${selectedAddress!['kode_pos'] ?? ''}' : 'Alamat belum dipilih',
          'metode_pembayaran': paymentMethod == 0
              ? 'Saldo'
              : paymentMethod == 1
              ? 'Transfer Bank'
              : paymentMethod == 2
              ? 'E-wallet'
              : 'COD',
          'kurir': _selectedCouriers.values.isNotEmpty ? _selectedCouriers.values.join(', ') : 'Kurir belum dipilih',
          'items': widget.produk.map((item) {
            final selectedCourierName = _selectedCouriers[item.productId] ?? 'JNE';
            final selectedCourier = couriers.firstWhere((c) => c['nama'] == selectedCourierName, orElse: () => {'id': 1, 'nama': 'JNE', 'ongkir': 10000});
            return {'product_id': item.productId, 'qty': _quantities[item.productId] ?? item.quantity, 'harga': item.product.harga, 'kurir_id': selectedCourier['id'], 'ongkir': selectedCourier['ongkir']};
          }).toList(),
        })}',
      );
      print('Error submitting order: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membuat pesanan: $e')));
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _proof = pickedFile;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF3F2373),
        leading: IconButton(
          icon: const FaIcon(FontAwesomeIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Transaksi',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _alamatPengiriman(),
                  const SizedBox(height: 16),
                  _pembayaranSection(),
                  const SizedBox(height: 16),
                  _produkSection(),
                ],
              ),
      bottomNavigationBar: isLoading ? null : _footer(),
    );
  }

  Widget _alamatPengiriman() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Alamat Pengiriman',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (selectedAddress != null) ...[
              Text(
                selectedAddress!['nama_penerima'] ?? 'Penerima Tidak Diketahui',
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
              Text(
                '${selectedAddress!['alamat'] ?? ''}, ${selectedAddress!['kelurahan'] ?? ''}, ${selectedAddress!['kecamatan'] ?? ''}, ${selectedAddress!['kota'] ?? ''}, ${selectedAddress!['provinsi'] ?? ''}, ${selectedAddress!['kode_pos'] ?? ''}',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                selectedAddress!['telepon'] ?? 'Telepon tidak tersedia',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ] else ...[
              const Text(
                'Belum ada alamat utama yang dipilih',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
            if (selectedAddress == null)
              ElevatedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const AlamatSaya()),
                  );
                  await _fetchUserData();
                },
                child: const Text('Pilih Alamat (Wajib)'),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TambahAlamat(),
                        ),
                      );
                      if (result != null) {
                        setState(() {
                          selectedAddress = result;
                        });
                      }
                      await _fetchUserData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3F2373),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Tambah Alamat',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AlamatSaya(),
                        ),
                      ).then((_) async {
                        await _fetchUserData();
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3F2373),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text(
                      'Pilih Alamat',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pembayaranSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Pembayaran',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            RadioListTile<int>(
              value: 0,
              groupValue: paymentMethod,
              onChanged: (val) => setState(() => paymentMethod = val!),
              title: const Text('Saldo'),
              activeColor: const Color(0xFF3F2373),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 40.0),
              child: Text(
                'Saldo anda sebesar Rp${NumberFormat.decimalPattern('id').format(userSaldo)}',
                style: TextStyle(color: Colors.green[700]),
              ),
            ),
            RadioListTile<int>(
              value: 1,
              groupValue: paymentMethod,
              onChanged: (val) => setState(() => paymentMethod = val!),
              title: const Text('Transfer Bank'),
              activeColor: const Color(0xFF3F2373),
            ),
            if (paymentMethod == 1) ...[
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Pilih Bank',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                ),
                value: selectedBank,
                items:
                    bankAccounts.isNotEmpty
                        ? bankAccounts.map((bank) {
                          return DropdownMenuItem<String>(
                            value: bank['name'],
                            child: Text(
                              '${bank['name']} - Rekening: ${bank['account'].toString()}',
                            ),
                          );
                        }).toList()
                        : [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Tidak ada bank tersedia'),
                          ),
                        ],
                onChanged:
                    bankAccounts.isNotEmpty
                        ? (val) => setState(() => selectedBank = val)
                        : null,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _pickImage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F2373),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Unggah Bukti Transfer',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              if (_proof != null) Text('Bukti Transfer: ${_proof!.name}'),
            ],
            RadioListTile<int>(
              value: 2,
              groupValue: paymentMethod,
              onChanged: (val) => setState(() => paymentMethod = val!),
              title: const Text('E-wallet'),
              activeColor: const Color(0xFF3F2373),
            ),
            if (paymentMethod == 2) ...[
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Pilih E-wallet',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                ),
                value: selectedEwallet,
                items:
                    eWallets.isNotEmpty
                        ? eWallets.map((ewallet) {
                          return DropdownMenuItem<String>(
                            value: ewallet['name'],
                            child: Text(
                              '${ewallet['name']} - Akun: ${ewallet['account'].toString()}',
                            ),
                          );
                        }).toList()
                        : [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Tidak ada e-wallet tersedia'),
                          ),
                        ],
                onChanged:
                    eWallets.isNotEmpty
                        ? (val) => setState(() => selectedEwallet = val)
                        : null,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _pickImage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F2373),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Unggah Bukti Pembayaran',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              if (_proof != null) Text('Bukti Pembayaran: ${_proof!.name}'),
            ],
            RadioListTile<int>(
              value: 3,
              groupValue: paymentMethod,
              onChanged: (val) => setState(() => paymentMethod = val!),
              title: const Text('COD (Bayar di Tempat)'),
              activeColor: const Color(0xFF3F2373),
            ),
          ],
        ),
      ),
    );
  }

  Widget _produkSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Detail Produk',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            ...widget.produk.map((item) {
              final qty = _quantities[item.productId] ?? item.quantity;
              final subtotalItem = item.product.harga * qty;
              final totalWeight = item.product.berat * qty;
              final imageUrl =
                  item.product.gambar.isNotEmpty
                      ? item.product.gambar[0]
                      : 'https://via.placeholder.com/80';

              List<dynamic> courierIds = [];
              try {
                courierIds = jsonDecode(item.product.jenisPengiriman);
              } catch (e) {
                debugPrint(
                  'Error parsing jenis_pengiriman for product ${item.productId}: $e',
                );
              }

              final filteredCouriers =
                  couriers
                      .where((c) => courierIds.contains(c['id'].toString()))
                      .toList();

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            placeholder:
                                (context, url) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                            errorWidget:
                                (context, url, error) =>
                                    const Icon(Icons.error),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDetailRow(
                                'Nama Produk',
                                item.product.namaProduk,
                                isBold: true,
                              ),
                              const Divider(),
                              _buildDetailRow(
                                'Harga',
                                'Rp${NumberFormat.decimalPattern('id').format(item.product.harga)}',
                              ),
                              const Divider(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Jumlah',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.purple,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.remove_circle,
                                          color: Colors.purple,
                                        ),
                                        onPressed:
                                            () => _decrementQty(item.productId),
                                      ),
                                      Text(
                                        '$qty',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Colors.purple,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.add_circle,
                                          color: Colors.purple,
                                        ),
                                        onPressed:
                                            () => _incrementQty(
                                              item.productId,
                                              item.product.stok,
                                            ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(),
                              _buildDetailRow(
                                'Total Berat',
                                '${NumberFormat.decimalPattern('id').format(totalWeight)} gr',
                              ),
                              const Divider(),
                              _buildDetailRow(
                                'Subtotal',
                                'Rp${NumberFormat.decimalPattern('id').format(subtotalItem)}',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (filteredCouriers.isNotEmpty)
                      Container(
                        height: 60,
                        child: DropdownButtonFormField<String>(
                          decoration: InputDecoration(
                            labelText:
                                'Pilih Pengiriman untuk ${item.product.namaProduk}',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                          ),
                          value: _selectedCouriers[item.productId],
                          items:
                              filteredCouriers.map((courier) {
                                return DropdownMenuItem<String>(
                                  value: courier['nama'],
                                  child: Text(
                                    '${courier['nama']} - Rp${NumberFormat.decimalPattern('id').format(courier['ongkir'])}',
                                  ),
                                );
                              }).toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedCouriers[item.productId] = val!;
                            });
                          },
                        ),
                      )
                    else
                      const Text(
                        'Tidak ada opsi pengiriman tersedia',
                        style: TextStyle(color: Colors.red),
                      ),
                  ],
                ),
              );
            }).toList(),
            const Divider(),
            _buildDetailRow(
              'Total Ongkos Kirim',
              'Rp${NumberFormat.decimalPattern('id').format(totalOngkir)}',
            ),
            const Divider(),
            _buildDetailRow(
              'Total Keranjang',
              'Rp${NumberFormat.decimalPattern('id').format(totalBayar)}',
              isBold: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _footer() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.grey[200],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Belanja',
                style: TextStyle(color: Colors.grey, fontSize: 18),
              ),
              Text(
                'Rp${NumberFormat.decimalPattern('id').format(totalBayar)}',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          ElevatedButton(
            onPressed:
                isFormValid && isSaldoCukup
                    ? _submitOrder
                    : () {
                      if (!isSaldoCukup) {
                        showDialog(
                          context: context,
                          builder:
                              (_) => AlertDialog(
                                title: const Text('Saldo Tidak Cukup'),
                                content: const Text(
                                  'Silakan isi saldo Anda terlebih dahulu.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Tutup'),
                                  ),
                                ],
                              ),
                        );
                      } else if (!isFormValid) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Lengkapi semua data terlebih dahulu',
                            ),
                          ),
                        );
                      }
                    },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isFormValid && isSaldoCukup
                      ? const Color(0xFF3F2373)
                      : Colors.grey,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Bayar Sekarang',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.purple,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              color: Colors.purple,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
