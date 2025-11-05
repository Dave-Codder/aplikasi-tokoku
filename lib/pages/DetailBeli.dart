import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/AlamatSaya.dart';
import 'package:tokoku_app/pages/DeskripsiProduk.dart';
import 'package:tokoku_app/pages/PesananBerhasil.dart';
import 'package:tokoku_app/pages/TambahAlamat.dart';
import 'package:tokoku_app/pages/Models/Transaksi.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';

class DetailBeli extends StatefulWidget {
  final DeskripsiProduct product;
  final int quantity;

  const DetailBeli({Key? key, required this.product, required this.quantity})
    : super(key: key);

  @override
  _DetailBeliState createState() => _DetailBeliState();
}

class _DetailBeliState extends State<DetailBeli> {
  int _quantity = 1;
  bool useVoucher = false;
  int paymentMethod = 0; // 0: Saldo, 1: Transfer Bank
  String? selectedCourier;
  String? selectedService;
  Map<String, dynamic>? selectedAddress;
  double userSaldo = 0.0;
  bool isLoading = true;
  String? _token;

  @override
  void initState() {
    super.initState();
    _quantity = widget.quantity;
    selectedCourier = 'JNE';
    selectedService = 'JTR (Rp200000) Estimasi 1-2 hari';
    _fetchToken();
    _fetchUserData();
    _fetchCouriers();
  }

  Future<void> _fetchToken() async {
    final token = await getToken();
    setState(() {
      _token = token;
    });
  }

  Future<void> _fetchUserData() async {
    final token = await getToken();
    try {
      final userResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/user'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (userResponse.statusCode == 200) {
        final userData = jsonDecode(userResponse.body);
        setState(() {
          userSaldo = double.parse(userData['saldo'].toString());
        });
      }

      final addressResponse = await http
          .get(
            Uri.parse('$BASE_URL/api/addresses?utama=1'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (addressResponse.statusCode == 200) {
        final addressData = jsonDecode(addressResponse.body);
        if (addressData is List && addressData.isNotEmpty) {
          setState(() {
            selectedAddress = addressData[0];
          });
        }
      }
    } catch (e) {
      print('Error fetching user data: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchCouriers() async {
    final token = await getToken();
    try {
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/couriers'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final couriers = jsonDecode(response.body) as List;
        if (couriers.isNotEmpty) {
          setState(() {
            selectedCourier = couriers[0]['nama'];
            selectedService = couriers[0]['services'][0]['nama'];
          });
        }
      }
    } catch (e) {
      print('Error fetching couriers: $e');
    }
  }

  void _incrementQty() {
    setState(() {
      if (_quantity < widget.product.stock) {
        _quantity++;
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Stok tidak mencukupi')));
      }
    });
  }

  void _decrementQty() {
    setState(() {
      if (_quantity > 1) {
        _quantity--;
      }
    });
  }

  int get subtotal => widget.product.price * _quantity;
  int get ongkir => selectedService?.contains('JTR') ?? true ? 200000 : 150000;
  int get totalBayar => subtotal + ongkir;
  bool get isFormValid =>
      selectedAddress != null &&
      selectedCourier != null &&
      selectedService != null;
  bool get isSaldoCukup => paymentMethod == 0 ? userSaldo >= totalBayar : true;

  Future<void> _submitOrder() async {
    final token = await getToken();
    final userId = await getUserId();

    if (_quantity > widget.product.stock) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Stok tidak mencukupi')));
      return;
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
              'pelanggan_id': userId,
              'total_pembayaran': totalBayar,
              'alamat_pengiriman':
                  selectedAddress != null
                      ? '${selectedAddress!['alamat']}, ${selectedAddress!['kelurahan']}, ${selectedAddress!['kecamatan']}, ${selectedAddress!['kota']}, ${selectedAddress!['provinsi']}, ${selectedAddress!['kode_pos']}'
                      : '',
              'kurir': selectedCourier,
              'status': 'pending',
              'items': [
                {
                  'produk_id': widget.product.productId,
                  'jumlah': _quantity,
                  'harga_satuan': widget.product.price,
                  'sub_total': widget.product.price * _quantity,
                },
              ],
              'payment': {
                'payment_method_id': paymentMethod == 0 ? 1 : 2,
                'jumlah': totalBayar,
                'status': 'pending',
              },
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        final orderId = responseData['order_id'];
        final nomorPembayaran =
            responseData['nomor_pembayaran'] ?? 'ORD-$orderId';

        final transaksi = TransaksiModel(
          namaProduk: widget.product.title,
          gambar:
              widget.product.gambar.isNotEmpty ? widget.product.gambar[0] : '',
          quantity: _quantity,
          harga: widget.product.price,
          total: totalBayar,
          metodePembayaran:
              paymentMethod == 0 ? 'Saldo Dave Mall' : 'Transfer Bank',
          alamat:
              selectedAddress != null
                  ? '${selectedAddress!['alamat']}, ${selectedAddress!['kelurahan']}, ${selectedAddress!['kecamatan']}, ${selectedAddress!['kota']}, ${selectedAddress!['provinsi']}, ${selectedAddress!['kode_pos']}'
                  : 'Alamat belum dipilih',
          kurir: '$selectedCourier - $selectedService',
          nomorPembayaran: nomorPembayaran,
          statusPembayaran: 'pending',
          statusPengiriman: 'ready',
          productId: widget.product.productId,
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PesananBerhasil(daftarProduk: [transaksi]),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat pesanan: ${response.body}')),
        );
      }
    } catch (e) {
      print('Error submitting order: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membuat pesanan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final int singlePrice = product.price;
    final int subtotal = singlePrice * _quantity;
    final double totalWeight = product.weight * _quantity;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: const Color(0xFF3F2373),
        leading: IconButton(
          icon: const FaIcon(FontAwesomeIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          product.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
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
                  _pengirimanSection(),
                  const SizedBox(height: 16),
                  _produkSection(subtotal, totalWeight.toInt()),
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
                selectedAddress!['nama_penerima'],
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
              Text(
                '${selectedAddress!['alamat']}, ${selectedAddress!['kelurahan']}, ${selectedAddress!['kecamatan']}, ${selectedAddress!['kota']}, ${selectedAddress!['provinsi']}, ${selectedAddress!['kode_pos']}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
              Text(
                '${selectedAddress!['nama_penerima']}, ${selectedAddress!['telepon']}',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ] else ...[
              const Text(
                'Belum ada alamat yang dipilih',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => TambahAlamat()),
                      );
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
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => AlamatSaya()),
                      );
                      if (result != null) {
                        setState(() {
                          selectedAddress = result;
                        });
                      }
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
              onChanged: (val) {
                setState(() {
                  paymentMethod = val!;
                });
              },
              title: const Text('Saldo Dave Mall'),
              activeColor: const Color(0xFF3F2373),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 40.0),
              child: Text(
                'Saldo anda sebesar Rp${userSaldo.toStringAsFixed(0)}',
                style: TextStyle(color: Colors.green[700]),
              ),
            ),
            RadioListTile<int>(
              value: 1,
              groupValue: paymentMethod,
              onChanged: (val) {
                setState(() {
                  paymentMethod = val!;
                });
              },
              title: const Text('Transfer Bank'),
              activeColor: const Color(0xFF3F2373),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Gunakan Voucher/Promo'),
                const Spacer(),
                Switch(
                  value: useVoucher,
                  onChanged: (val) {
                    setState(() {
                      useVoucher = val;
                    });
                  },
                  activeColor: const Color(0xFF3F2373),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pengirimanSection() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Pengiriman',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              value: selectedCourier,
              items: const [
                DropdownMenuItem(child: Text('JNE'), value: 'JNE'),
                DropdownMenuItem(child: Text('Reguler'), value: 'reguler'),
              ],
              onChanged: (val) {
                setState(() {
                  selectedCourier = val!;
                  selectedService =
                      val == 'JNE'
                          ? 'JTR (Rp200000) Estimasi 1-2 hari'
                          : 'Reguler (Rp150000) Estimasi 2-3 hari';
                });
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              value: selectedService,
              items: [
                DropdownMenuItem(
                  child: Text(
                    selectedCourier == 'JNE'
                        ? 'JTR (Rp200000) Estimasi 1-2 hari'
                        : 'Reguler (Rp150000) Estimasi 2-3 hari',
                  ),
                  value:
                      selectedCourier == 'JNE'
                          ? 'JTR (Rp200000) Estimasi 1-2 hari'
                          : 'Reguler (Rp150000) Estimasi 2-3 hari',
                ),
              ],
              onChanged: (val) {
                setState(() {
                  selectedService = val!;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _produkSection(int subtotal, int totalWeight) {
    final imageUrl =
        widget.product.gambar.isNotEmpty
            ? widget.product.gambar[0]
            : 'https://via.placeholder.com/80';
    print(
      'Displaying product ID: ${widget.product.productId}, Image URL: $imageUrl',
    );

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
                    httpHeaders:
                        _token != null
                            ? {'Authorization': 'Bearer $_token'}
                            : null,
                    placeholder:
                        (context, url) =>
                            const Center(child: CircularProgressIndicator()),
                    errorWidget: (context, url, error) {
                      print('Image load error for URL: $url, Error: $error');
                      return const Icon(Icons.error);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                        'Nama Produk',
                        widget.product.title,
                        isBold: true,
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Harga',
                        'Rp${widget.product.price.toStringAsFixed(0)}',
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                onPressed: _decrementQty,
                              ),
                              Text(
                                '$_quantity',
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
                                onPressed: _incrementQty,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Total Berat',
                        '${totalWeight.toStringAsFixed(0)} gr',
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Subtotal',
                        'Rp${subtotal.toStringAsFixed(0)}',
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Ongkos Kirim',
                        'Rp${ongkir.toStringAsFixed(0)}',
                      ),
                      const Divider(),
                      _buildDetailRow(
                        'Total Keranjang',
                        'Rp${totalBayar.toStringAsFixed(0)}',
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ],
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
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              Text(
                'Rp${totalBayar.toStringAsFixed(0)}',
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
