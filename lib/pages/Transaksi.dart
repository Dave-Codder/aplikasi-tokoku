import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tokoku_app/pages/Models/Transaksi.dart' as model;
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';

class Transaksi extends StatefulWidget {
  final model.TransaksiModel? transaksiBaru;

  const Transaksi({Key? key, this.transaksiBaru}) : super(key: key);

  static const Color primaryColor = Color(0xFF3F2179);
  static const Color accentColor = Color(0xFFA18CC9);
  static const Color tabActiveColor = Color(0xFF3F2179);
  static const Color tabInactiveColor = Color(0xFFA18CC9);

  @override
  State<Transaksi> createState() => _TransaksiState();
}

class _TransaksiState extends State<Transaksi>
    with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> transaksiList = [];
  bool isLoading = true;
  bool isDeleting = false;
  Timer? _pollingTimer;
  model.TransaksiModel? _localTransaksiBaru;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchTransaksiDariServer();
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) _fetchTransaksiDariServer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.transaksiBaru != null &&
        _localTransaksiBaru != widget.transaksiBaru) {
      _localTransaksiBaru = widget.transaksiBaru;
      _addOrUpdateTransaksiBaru();
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _toMap(model.TransaksiModel transaksi) {
    return {
      'nama': transaksi.namaProduk,
      'gambar':
          transaksi.gambar.isNotEmpty
              ? transaksi.gambar
              : '$BASE_URL/storage/default.jpg',
      'jumlah': transaksi.quantity,
      'total': transaksi.total,
      'statusPembayaran': transaksi.statusPembayaran,
      'statusPengiriman': transaksi.statusPengiriman,
      'productId': transaksi.productId,
      'orderId': transaksi.nomorPembayaran.split('ORD-').last,
    };
  }

  void _addOrUpdateTransaksiBaru() {
    if (_localTransaksiBaru != null) {
      final baru = _toMap(_localTransaksiBaru!);
      final itemKey = '${baru['orderId']}-${baru['productId']}';
      final sudahAda = transaksiList.any(
        (item) => '${item['orderId']}-${item['productId']}' == itemKey,
      );
      if (!sudahAda) {
        setState(() {
          transaksiList.insert(0, baru);
        });
      }
    }
  }

  Future<void> _fetchTransaksiDariServer() async {
    final userId = await getUserId();

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User tidak terautentikasi')),
      );
      setState(() => isLoading = false);
      return;
    }

    final url = Uri.parse('$BASE_URL/api/orders/user/$userId');

    try {
      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer ${await getToken()}'},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        print('API Response: $data');
        final Set<String> processedItems = {};
        final List<Map<String, dynamic>> hasil = [];

        for (var order in data) {
          final orderStatus = order['status'] ?? 'Pending';
          final shipment = order['shipments']?.firstWhere(
            (s) => true,
            orElse: () => <String, dynamic>{},
          );
          final shipmentStatus = shipment?['status'] ?? orderStatus;
          if (shipmentStatus.toLowerCase() != 'dibatalkan') {
            for (var item in order['order_items']) {
              final produk = item['product'];
              if (produk == null) continue;
              final orderId = order['id'].toString();
              final productId = produk['id'].toString();
              final itemKey = '$orderId-$productId';
              if (!processedItems.contains(itemKey)) {
                print(
                  'Order ID: ${order['id']}, Product ID: $productId, Shipment Status: $shipmentStatus',
                );
                processedItems.add(itemKey);
                hasil.add({
                  'nama': produk['nama_produk'] ?? 'Produk Tidak Diketahui',
                  'gambar':
                      '$BASE_URL/storage/${produk['images']?.first['url_gambar'] ?? 'https://via.placeholder.com/50'}',
                  'jumlah': item['jumlah'],
                  'total': item['sub_total'],
                  'statusPembayaran': order['payment']['status'] ?? 'Pending',
                  'statusPengiriman': shipmentStatus,
                  'orderId': order['id'],
                  'productId': produk['id'],
                });
              }
            }
          }
        }

        if (_localTransaksiBaru != null) {
          final baru = _toMap(_localTransaksiBaru!);
          final itemKey = '${baru['orderId']}-${baru['productId']}';
          if (!processedItems.contains(itemKey)) {
            processedItems.add(itemKey);
            hasil.insert(0, baru);
          }
        }

        setState(() {
          transaksiList = hasil;
          isLoading = false;
        });
      } else {
        throw Exception('Gagal mengambil data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error saat fetch transaksi: $e');
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat transaksi: $e')));
    }
  }

  Future<void> _deleteTransaction(int orderId, int index) async {
    setState(() => isDeleting = true);
    final url = Uri.parse('$BASE_URL/api/orders/$orderId');
    try {
      final response = await http.delete(
        url,
        headers: {'Authorization': 'Bearer ${await getToken()}'},
      );
      print(
        'Delete Response Status: ${response.statusCode}, Body: ${response.body}',
      ); // Debug log
      if (response.statusCode == 200 || response.statusCode == 204) {
        // Terima 204 No Content juga
        final responseData = jsonDecode(response.body);
        if (responseData['success'] == true || response.statusCode == 204) {
          setState(() {
            transaksiList.removeAt(index); // Hapus item dari daftar
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Pesanan berhasil dibatalkan')),
          );
          _fetchTransaksiDariServer(); // Sinkronisasi dengan server
        } else {
          throw Exception(
            'Pembatalan gagal: ${responseData['message'] ?? 'Unknown error'}',
          );
        }
      } else {
        throw Exception(
          'Gagal membatalkan pesanan: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal membatalkan pesanan: $e')));
    } finally {
      setState(() => isDeleting = false);
    }
  }

  void _showTransactionDetails(int orderId) {
    final Map<String, dynamic> transaction = Map<String, dynamic>.from(
      transaksiList.firstWhere(
        (item) => item['orderId'] == orderId,
        orElse: () => <String, dynamic>{},
      ),
    );

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Detail Transaksi'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Nama Produk: ${transaction['nama']}'),
                  Text('Jumlah: ${transaction['jumlah']}'),
                  Text('Total: Rp${transaction['total'].toString()}'),
                  Text('Status Pembayaran: ${transaction['statusPembayaran']}'),
                  Text('Status Pengiriman: ${transaction['statusPengiriman']}'),
                  if (transaction['orderId'] != null)
                    Text('Order ID: ${transaction['orderId']}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return isLoading
        ? const Center(child: CircularProgressIndicator())
        : transaksiList.isEmpty
        ? Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 100,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Belum ada transaksi yang sedang berlangsung.\nAyo mulai belanja!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Transaksi.primaryColor),
                ),
              ],
            ),
          ),
        )
        : RefreshIndicator(
          onRefresh: _fetchTransaksiDariServer,
          child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: transaksiList.length,
            itemBuilder: (context, index) {
              final item = transaksiList[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CachedNetworkImage(
                    imageUrl: item['gambar'],
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    placeholder:
                        (context, url) => const CircularProgressIndicator(),
                    errorWidget:
                        (context, url, error) => const Icon(
                          Icons.image_not_supported,
                          size: 50,
                          color: Colors.grey,
                        ),
                  ),
                  title: Text(
                    item['nama'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jumlah: ${item['jumlah']}'),
                      Text('Total: Rp${item['total'].toString()}'),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.payment,
                            size: 16,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Pembayaran: ${item['statusPembayaran']}',
                              style: TextStyle(
                                color:
                                    item['statusPembayaran'].toLowerCase() ==
                                            'sudah dibayar'
                                        ? Colors.green
                                        : Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.local_shipping,
                            size: 16,
                            color: Colors.blue,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Pengiriman: ${item['statusPengiriman']}',
                              style: TextStyle(
                                color:
                                    item['statusPengiriman'].toLowerCase() ==
                                            'selesai dikirim'
                                        ? Colors.green
                                        : item['statusPengiriman']
                                                .toLowerCase() ==
                                            'dalam perjalanan'
                                        ? Colors.blue
                                        : item['statusPengiriman']
                                                .toLowerCase() ==
                                            'menunggu pengiriman'
                                        ? Colors.orange
                                        : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing:
                      isDeleting
                          ? const CircularProgressIndicator()
                          : IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.white),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () {
                              _showCancelConfirmation(context, index);
                            },
                          ),
                  onTap: () {
                    if (item['orderId'] != null) {
                      _showTransactionDetails(item['orderId']);
                    }
                  },
                ),
              );
            },
          ),
        );
  }

  void _showCancelConfirmation(BuildContext context, int index) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Konfirmasi'),
            content: const Text('Batalkan pesanan ini?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () {
                  final orderId = transaksiList[index]['orderId'];
                  _deleteTransaction(orderId, index);
                  Navigator.pop(context);
                },
                child: const Text(
                  'Batalkan',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }
}
