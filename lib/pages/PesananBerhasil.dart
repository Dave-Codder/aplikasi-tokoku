import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:tokoku_app/pages/Utama.dart';
import 'package:tokoku_app/pages/Models/Transaksi.dart';
import 'package:tokoku_app/pages/Transaksi.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PesananBerhasil extends StatelessWidget {
  final List<TransaksiModel> daftarProduk;

  // Optional transaksi utama, bisa diambil dari daftarProduk[0] jika null
  final TransaksiModel? transaksi;

  const PesananBerhasil({
    Key? key,
    required this.daftarProduk,
    this.transaksi,
  }) : super(key: key);

  Future<void> sendOrderToApi({
    required String alamatPengiriman,
    required String metodePembayaran,
    required String kurir,
    required List<TransaksiModel> daftarProduk,
  }) async {
    final url = Uri.parse('$BASE_URL/api/orders');
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      print('Token tidak ditemukan');
      return;
    }

    final totalPembayaran = daftarProduk.fold<int>(
      0,
      (sum, item) => sum + (item.harga * item.quantity),
    );

    try {
      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'alamat_pengiriman': alamatPengiriman,
          'metode_pembayaran': metodePembayaran,
          'kurir': kurir,
          'total_pembayaran': totalPembayaran,
          'items': daftarProduk.map((item) => item.toItemJson()).toList(),
        }),
      );

      if (response.statusCode == 201) {
        print('Pesanan berhasil dikirim');
      } else {
        print('Gagal kirim pesanan: ${response.statusCode}');
        print('Body: ${response.body}');
      }
    } catch (e) {
      print('Error kirim pesanan: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pakai transaksi utama jika ada, kalau tidak ambil produk pertama
    final mainTransaksi = transaksi ?? (daftarProduk.isNotEmpty ? daftarProduk[0] : null);

    // Kalau data transaksi utama kosong, tampilkan error sederhana
    if (mainTransaksi == null) {
      return Scaffold(
        body: Center(
          child: Text('Data pesanan tidak ditemukan'),
        ),
      );
    }

    Future.delayed(Duration.zero, () {
      sendOrderToApi(
        alamatPengiriman: mainTransaksi.alamat,
        metodePembayaran: mainTransaksi.metodePembayaran,
        kurir: mainTransaksi.kurir,
        daftarProduk: daftarProduk,
      );
    });

    return Scaffold(
      backgroundColor: const Color(0xFF3F2373),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min, 
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Pesanan Berhasil Dibuat',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: mainTransaksi.gambar.isNotEmpty
                      ? mainTransaksi.gambar
                      : 'https://via.placeholder.com/150',
                  width: 150,
                  height: 150,
                  fit: BoxFit.cover,
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator(color: Colors.white)),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.broken_image, size: 150, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                mainTransaksi.namaProduk,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Jumlah: ${mainTransaksi.quantity}',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              Text(
                'Harga: Rp${mainTransaksi.harga}',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white24),
              const SizedBox(height: 16),
              Text(
                'Total: Rp${daftarProduk.fold<int>(0, (sum, item) => sum + item.total)}',
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              Text(
                'Metode Pembayaran: ${mainTransaksi.metodePembayaran}',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              Text(
                'Kurir: ${mainTransaksi.kurir}',
                style: const TextStyle(color: Colors.white70),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Alamat: ${mainTransaksi.alamat}',
                style: const TextStyle(color: Colors.white70),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => Utama()),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                icon: const FaIcon(FontAwesomeIcons.home),
                label: const Text("UTAMA"),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Transaksi(transaksiBaru: mainTransaksi),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                icon: const FaIcon(FontAwesomeIcons.receipt),
                label: const Text("LIHAT TRANSAKSI"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
