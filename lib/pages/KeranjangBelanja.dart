import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/DetailTransaksi.dart';
import 'package:tokoku_app/pages/Models/cart.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class KeranjangBelanja extends StatefulWidget {
  const KeranjangBelanja({super.key});

  @override
  State<KeranjangBelanja> createState() => _KeranjangBelanjaState();
}

class _KeranjangBelanjaState extends State<KeranjangBelanja> {
  late Future<List<CartItem>> _futureKeranjang;

  Future<List<CartItem>> fetchKeranjang() async {
    final token = await getToken();
    print('Token: $token');
    print('URL: $BASE_URL/api/cart');

    final response = await http
        .get(
          Uri.parse('$BASE_URL/api/cart'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw TimeoutException('Permintaan ke server timeout');
          },
        );

    print('RESPONSE STATUS: ${response.statusCode}');
    print('RESPONSE BODY: ${response.body}');

    if (response.statusCode == 200) {
      try {
        if (response.body.isEmpty) {
          throw Exception('Respons server kosong');
        }
        final jsonData = jsonDecode(response.body);
        final List<dynamic> jsonList =
            jsonData is List
                ? jsonData
                : jsonData['data'] ?? jsonData['cart'] ?? [];
        print('JSON DECODED: $jsonList');
        return jsonList.map((item) => CartItem.fromJson(item)).toList();
      } catch (e) {
        print('Error parsing JSON: $e');
        throw Exception('Gagal parse data keranjang: $e');
      }
    } else {
      print('Error response: ${response.body}');
      throw Exception('Gagal ambil data keranjang: ${response.statusCode}');
    }
  }

  Future<void> deleteCartItem(int cartItemId) async {
    final token = await getToken();
    print('Deleting cart item ID: $cartItemId');
    print('URL: $BASE_URL/api/cart/$cartItemId');

    final response = await http
        .delete(
          Uri.parse('$BASE_URL/api/cart/$cartItemId'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        )
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            throw TimeoutException('Permintaan ke server timeout');
          },
        );

    print('DELETE RESPONSE STATUS: ${response.statusCode}');
    print('DELETE RESPONSE BODY: ${response.body}');

    if (response.statusCode == 200) {
      return;
    } else {
      try {
        final errorJson = jsonDecode(response.body);
        final errorMessage = errorJson['message'] ?? 'Terjadi kesalahan';
        throw Exception(errorMessage);
      } catch (_) {
        throw Exception('Gagal menghapus item: ${response.body}');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _futureKeranjang = fetchKeranjang();
  }

  int hitungTotal(List<CartItem> data) {
    return data.fold(
      0,
      (sum, item) => sum + (item.product.harga * item.quantity).toInt(),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryBlue = Color(0xFF3A9BF5);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B2A82),
        leading: IconButton(
          icon: const FaIcon(FontAwesomeIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Keranjang Belanja',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: FutureBuilder<List<CartItem>>(
        future: _futureKeranjang,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Gagal memuat data: ${snapshot.error}'),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _futureKeranjang = fetchKeranjang();
                      });
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          }

          final keranjangList = snapshot.data!;
          final totalBelanja = hitungTotal(keranjangList);
          if (keranjangList.isEmpty) {
            return const Center(child: Text('Keranjang kosong'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: keranjangList.length,
                  itemBuilder: (context, index) {
                    final cartItem = keranjangList[index];
                    final produk = cartItem.product;
                    final quantity = cartItem.quantity;
                    final subtotal = (produk.harga * quantity).toInt();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child:
                                produk.gambar.isNotEmpty
                                    ? CachedNetworkImage(
                                      imageUrl: produk.gambar[0],
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                      placeholder:
                                          (context, url) => Container(
                                            width: 80,
                                            height: 80,
                                            color: Colors.grey[300],
                                            child: const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                          ),
                                      errorWidget: (context, url, error) {
                                        print(
                                          'CachedNetworkImage error: $error, URL: $url',
                                        );
                                        return Container(
                                          width: 80,
                                          height: 80,
                                          color: Colors.grey[300],
                                          child: const Icon(Icons.broken_image),
                                        );
                                      },
                                    )
                                    : Container(
                                      width: 80,
                                      height: 80,
                                      color: Colors.grey[300],
                                      child: Center(
                                        child: Text(
                                          produk.namaProduk.isNotEmpty
                                              ? produk.namaProduk.substring(
                                                0,
                                                1,
                                              )
                                              : '',
                                          style: const TextStyle(
                                            fontSize: 24,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  produk.namaProduk,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text('Jumlah: $quantity'),
                                Text(
                                  'Harga: Rp. ${produk.harga.toStringAsFixed(0)}',
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Subtotal: Rp. $subtotal',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.purple[900],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await deleteCartItem(cartItem.id);
                                          setState(() {
                                            _futureKeranjang = fetchKeranjang();
                                          });
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Item dihapus dari keranjang',
                                              ),
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        } catch (e) {
                                          print('Error deleting item: $e');
                                          String errorMessage = e
                                              .toString()
                                              .replaceFirst('Exception: ', '');
                                          try {
                                            final errorJson = jsonDecode(
                                              errorMessage,
                                            );
                                            errorMessage =
                                                errorJson['message'] ??
                                                errorMessage;
                                          } catch (_) {}
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Gagal menghapus item: $errorMessage',
                                              ),
                                              duration: const Duration(
                                                seconds: 3,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                color: Colors.grey.shade300,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Belanja',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Rp. $totalBelanja',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.purple[900],
                          ),
                        ),
                      ],
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (_) => DetailTransaksi(produk: keranjangList),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple[900],
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'LANJUT',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
