import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/DetailBeli.dart';
import 'package:tokoku_app/pages/FavoritSaya.dart';
import 'package:tokoku_app/pages/KeranjangBelanja.dart';
import 'package:tokoku_app/pages/Pesan.dart';
import 'package:tokoku_app/pages/Transaksi.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Ulasan.dart';

class DeskripsiProduk extends StatefulWidget {
  final int productId;

  const DeskripsiProduk({super.key, required this.productId});

  @override
  _DeskripsiProdukState createState() => _DeskripsiProdukState();
}

class Courier {
  final int id;
  final String nama;
  final String? deskripsi;

  Courier({required this.id, required this.nama, this.deskripsi});

  factory Courier.fromJson(Map<String, dynamic> json) {
    return Courier(
      id:
          json['id'] is int
              ? json['id']
              : int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
    );
  }
}

class DeskripsiProduct {
  final int productId;
  final String title;
  final int price;
  final List<String> gambar;
  final int stock;
  final String description;
  final String postingDate;
  final String condition;
  final double weight;
  final String weightUnit;
  final List<Courier> couriers;

  DeskripsiProduct({
    required this.productId,
    required this.title,
    required this.price,
    required this.gambar,
    required this.stock,
    required this.description,
    required this.postingDate,
    required this.condition,
    required this.weight,
    required this.weightUnit,
    required this.couriers,
  });

  factory DeskripsiProduct.fromJson(Map<String, dynamic> json) {
    // Helper to safely get int from various formats
    int parseInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? 0;
    }

    double parseDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    String pickString(List<String> keys, {String fallback = ''}) {
      for (final k in keys) {
        if (json.containsKey(k) && json[k] != null) return json[k].toString();
      }
      return fallback;
    }

    // Normalize images: support 'images' (list of objects), 'gambar' (list of strings), or 'photos'
    List<String> normalizeImages() {
      final List<String> out = [];
      try {
        if (json['images'] is List) {
          for (final img in json['images']) {
            if (img == null) continue;
            if (img is String) {
              final s = img;
              if (s.startsWith('http')) {
                out.add(s);
              } else {
                out.add('$BASE_URL/storage/$s');
              }
            } else if (img is Map) {
              final url = img['url_gambar'] ?? img['url'] ?? img['path'] ?? img['filename'];
              if (url != null) {
                final su = url.toString();
                if (su.startsWith('http')) {
                  out.add(su);
                } else {
                  out.add('$BASE_URL/storage/$su');
                }
              }
            }
          }
        }
        
        if (json['gambar'] is List) {
          for (final img in json['gambar']) {
            if (img == null) continue;
            final s = img.toString();
            if (s.startsWith('http')) {
              out.add(s);
            } else if (s.isNotEmpty) {
              out.add('$BASE_URL/storage/$s');
            }
          }
        }
        
        if (json['photos'] is List) {
          for (final img in json['photos']) {
            if (img == null) continue;
            if (img is String) {
              final s = img;
              if (s.startsWith('http')) {
                out.add(s);
              } else {
                out.add('$BASE_URL/storage/$s');
              }
            } else if (img is Map) {
              final url = img['url'] ?? img['path'] ?? img['file'];
              if (url != null) {
                final su = url.toString();
                if (su.startsWith('http')) {
                  out.add(su);
                } else {
                  out.add('$BASE_URL/storage/$su');
                }
              }
            }
          }
        }
        
        // If no images found, add placeholder
        if (out.isEmpty) {
          out.add('https://via.placeholder.com/400');
        }
      } catch (e) {
        debugPrint('Error normalizing images: $e');
        out.add('https://via.placeholder.com/400');
      }
      return out;
    }

    // Normalize couriers: accept list of maps or a JSON string in 'jenis_pengiriman'
    List<Courier> normalizeCouriers() {
      final List<Courier> out = [];
      try {
        if (json['couriers'] is List) {
          for (final c in json['couriers']) {
            if (c is Map<String, dynamic>) out.add(Courier.fromJson(c));
          }
        } else if (json['jenis_pengiriman'] != null) {
          final v = json['jenis_pengiriman'];
          if (v is String) {
            try {
              final decoded = jsonDecode(v);
              if (decoded is List) {
                for (final id in decoded) {
                  final cid = parseInt(id);
                  out.add(Courier(id: cid, nama: cid.toString()));
                }
              }
            } catch (_) {
              // if it's comma separated
              final parts = v.toString().split(',');
              for (final p in parts) {
                final cid = parseInt(p.trim());
                if (cid != 0) out.add(Courier(id: cid, nama: cid.toString()));
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Error normalizing couriers: $e');
      }
      return out;
    }

    final gambarList = normalizeImages();

    return DeskripsiProduct(
      productId: parseInt(json['id']),
      title: pickString(['nama_produk', 'name', 'title'], fallback: ''),
      price: parseInt(json['harga'] ?? json['price'] ?? json['price_idr']),
      gambar: gambarList,
      stock: parseInt(json['stok'] ?? json['stock']),
      description: pickString(['deskripsi', 'description', 'detail'], fallback: ''),
      postingDate: pickString(['tgl_posting', 'created_at', 'posted_at'], fallback: ''),
      condition: pickString(['kondisi', 'condition'], fallback: ''),
      weight: parseDouble(json['berat'] ?? json['weight'] ?? json['weight_value']),
      weightUnit: pickString(['berat_unit', 'weight_unit', 'weight_unit_name'], fallback: 'g'),
      couriers: normalizeCouriers(),
    );
  }

  Map<String, dynamic> toItemJson(int quantity) {
    return {
      'product_id': productId.toString(),
      'quantity': quantity.toString(),
      'harga': price.toString(),
    };
  }
}

class _DeskripsiProdukState extends State<DeskripsiProduk> {
  late Future<DeskripsiProduct> _futureProduct;
  bool _isLocaleInitialized = false;
  bool _isFavorite = false;
  bool _isLoadingFavorite = false;

  @override
  void initState() {
    super.initState();
    print('Loading product details for ID: ${widget.productId}');
    initializeDateFormatting('id_ID').then((_) {
      setState(() {
        _isLocaleInitialized = true;
      });
    });
    _futureProduct = fetchProductDetail(widget.productId);
    _checkFavoriteStatus();
  }

  Future<void> _checkFavoriteStatus() async {
    final token = await getToken();
    if (token == null) return;

    try {
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/wishlists'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        final List<dynamic> wishlists = jsonData['data'] ?? [];
        if (mounted) {
          setState(() {
            _isFavorite = wishlists.any((item) => item['id'] == widget.productId);
          });
        }
      } else {
        print('Failed to check favorite status: ${response.body}');
      }
    } catch (e) {
      print('Error checking favorite status: $e');
    }
  }

  Future<void> _addToFavorite(DeskripsiProduct product) async {
    final token = await getToken();
    if (token == null) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    if (mounted) setState(() => _isLoadingFavorite = true);
    try {
      final response = await http
          .post(
            Uri.parse('$BASE_URL/api/wishlists'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'product_id': product.productId}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) setState(() => _isFavorite = true);
      } else {
        throw Exception('Gagal menambahkan favorit: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambahkan favorit: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoadingFavorite = false);
    }
  }

  Future<void> _removeFromFavorite(DeskripsiProduct product) async {
    final token = await getToken();
    if (token == null) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    if (mounted) setState(() => _isLoadingFavorite = true);
    try {
      final response = await http
          .delete(
            Uri.parse('$BASE_URL/api/wishlists/${product.productId}'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        if (mounted) setState(() => _isFavorite = false);
      } else {
        throw Exception('Gagal menghapus favorit: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menghapus favorit: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoadingFavorite = false);
    }
  }

  Future<void> _toggleFavorite(DeskripsiProduct product) async {
    if (_isLoadingFavorite) return;
    if (mounted) setState(() => _isLoadingFavorite = true);
    final token = await getToken();
    if (token == null) {
      Navigator.pushNamed(context, '/login');
      if (mounted) setState(() => _isLoadingFavorite = false);
      return;
    }

    try {
      final url =
          _isFavorite
              ? Uri.parse('$BASE_URL/api/wishlists/${product.productId}')
              : Uri.parse('$BASE_URL/api/wishlists');
      final response =
          _isFavorite
              ? await http.delete(
                  url,
                  headers: {'Authorization': 'Bearer $token'},
                )
              : await http.post(
                  url,
                  headers: {
                    'Authorization': 'Bearer $token',
                    'Content-Type': 'application/json',
                  },
                  body: jsonEncode({'product_id': product.productId}),
                );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          setState(() => _isFavorite = !_isFavorite);
          showFavoriteModal(context, product.title, _isFavorite);
        }
      } else if (response.statusCode == 500) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Server error, coba lagi nanti')),
          );
        }
      } else {
        throw Exception('Gagal toggle favorit: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingFavorite = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal toggle favorit: $e')));
      }
    }
  }

  Future<void> tambahKeKeranjang(DeskripsiProduct product, int quantity) async {
    final token = await getToken();
    if (token == null) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    final data = product.toItemJson(quantity);
    try {
      final response = await http.post(
        Uri.parse('$BASE_URL/api/cart'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showAddedToCartDialog(product.title);
      } else {
        throw Exception('Gagal tambah ke keranjang: ${response.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal menambah produk ke keranjang: $e')));
      }
    }
  }

  String _translateCondition(String condition) {
    switch (condition.toLowerCase()) {
      case 'used':
        return 'Bekas';
      case 'new':
        return 'Baru';
      default:
        return condition;
    }
  }

  Future<DeskripsiProduct> fetchProductDetail(int id) async {
    // First try local API
    try {
      final response = await http.get(Uri.parse('$BASE_URL/api/products/$id'));
      print('Local API Response for product $id: ${response.statusCode} ${response.body}');
      
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData != null) {
          dynamic productJson;
          if (jsonData is Map<String, dynamic>) {
            productJson = jsonData['data'] ?? jsonData['product'] ?? jsonData;
          } else {
            productJson = jsonData;
          }
          if (productJson is List && productJson.isNotEmpty) productJson = productJson[0];
          if (productJson is Map<String, dynamic>) {
            return DeskripsiProduct.fromJson(productJson);
          }
        }
      }

      // If product not found (404) or response was not valid
      if (response.statusCode == 404) {
        return await fetchDigiflazzProduct(id);
      }

      throw Exception('Failed to load product from local API: ${response.statusCode}');
    } catch (e) {
      print('Error with local API: $e');
      // If local API fails, try Digiflazz
      return await fetchDigiflazzProduct(id);
    }
  }

  Future<DeskripsiProduct> fetchDigiflazzProduct(int id) async {
    try {
      final digiflazzResponse = await http.get(Uri.parse('$BASE_URL/api/digiflazz/product/$id'));
      print('Digiflazz API Response for product $id: ${digiflazzResponse.statusCode} ${digiflazzResponse.body}');

      if (digiflazzResponse.statusCode == 200) {
        final jsonData = jsonDecode(digiflazzResponse.body);
        // Digiflazz API returns { data: {...} }
        final productData = (jsonData is Map<String, dynamic>) ? (jsonData['data'] ?? jsonData) : jsonData;

        if (productData is Map<String, dynamic>) {
          // Use buyer_sku_code as productId (string)
          final productId = productData['id']?.toString() ?? productData['buyer_sku_code']?.toString() ?? id.toString();
          // Image handling
          List<String> images = [];
          if (productData['gambar'] is List && productData['gambar'].isNotEmpty) {
            images = List<String>.from(productData['gambar'].map((img) => img.toString()));
          } else if (productData['images'] is List && productData['images'].isNotEmpty) {
            images = List<String>.from(productData['images'].map((img) {
              if (img is Map && img['url_gambar'] != null) return img['url_gambar'].toString();
              return img.toString();
            }));
          } else if (productData['image_url'] != null) {
            images = [productData['image_url'].toString()];
          } else if (productData['thumbnail'] != null) {
            images = [productData['thumbnail'].toString()];
          }
          if (images.isEmpty) images = ['https://via.placeholder.com/150'];

          return DeskripsiProduct(
            productId: int.tryParse(productId) ?? 0,
            title: productData['nama_produk'] ?? productData['product_name'] ?? '',
            price: int.tryParse(productData['harga']?.toString() ?? productData['price']?.toString() ?? '0') ?? 0,
            gambar: images,
            stock: int.tryParse(productData['stok']?.toString() ?? productData['stock']?.toString() ?? '9999') ?? 9999,
            description: productData['deskripsi'] ?? productData['desc'] ?? productData['description'] ?? '',
            postingDate: productData['tgl_posting']?.toString() ?? DateTime.now().toIso8601String(),
            condition: productData['kondisi']?.toString() ?? 'new',
            weight: double.tryParse(productData['berat']?.toString() ?? productData['weight']?.toString() ?? '0') ?? 0.0,
            weightUnit: productData['berat_unit']?.toString() ?? productData['weight_unit']?.toString() ?? 'g',
            couriers: [], // Digital product has no shipping
          );
        }
      }

      throw Exception('Failed to load product from Digiflazz API');
    } catch (e) {
      print('Error with Digiflazz API: $e');
      throw Exception('Failed to load product details');
    }
  }

  void _showBuyProductDialog(DeskripsiProduct product) {
    int quantity = 1;
    TextEditingController noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Jumlah',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () {
                                if (quantity > 1) {
                                  setState(() {
                                    quantity--;
                                  });
                                }
                              },
                            ),
                            Text(
                              '$quantity',
                              style: const TextStyle(fontSize: 18),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () {
                                if (quantity < product.stock) {
                                  setState(() {
                                    quantity++;
                                  });
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Jumlah melebihi stok tersedia',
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
                    const SizedBox(height: 20),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Catatan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: noteController,
                      decoration: InputDecoration(
                        hintText: 'Catatan tambahan',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.purple),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              minimumSize: const Size(100, 48), // Lebar minimum untuk "Tutup"
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                            child: const Text(
                              'Tutup',
                              style: TextStyle(
                                color: Colors.purple,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (_) => DetailBeli(
                                        product: product,
                                        quantity: quantity,
                                      ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple[900],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              minimumSize: const Size(double.infinity, 48),
                            ),
                            icon: const Icon(
                              Icons.shopping_basket,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'BELI',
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
          },
        );
      },
    );
  }

  void _showAddedToCartDialog(String productName) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    productName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Telah ditambahkan ke keranjang belanja',
                    style: TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  const Icon(
                    FontAwesomeIcons.shoppingCart,
                    size: 48,
                    color: Colors.purple,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Flexible(
                        fit: FlexFit.tight,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.purple),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size(100, 48), // Lebar minimum untuk "Tutup"
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          ),
                          child: const Text(
                            'Tutup',
                            style: TextStyle(
                              color: Colors.purple,
                              fontSize: 14,
                              // Mencegah teks terbalik baris
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const KeranjangBelanja(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple[900],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size(150, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(
                            Icons.shopping_bag,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Lihat Keranjang',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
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
    );
  }

  void showFavoriteModal(
    BuildContext context,
    String productName,
    bool isFavorite,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    productName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isFavorite
                        ? 'Ditambahkan ke favorit'
                        : 'Dihapus dari favorit',
                    style: const TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Icon(
                    isFavorite
                        ? FontAwesomeIcons.solidHeart
                        : FontAwesomeIcons.heart,
                    color: isFavorite ? Colors.red : Colors.grey,
                    size: 48,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Flexible(
                        fit: FlexFit.tight,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.purple),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size(100, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          ),
                          child: const Text(
                            'Tutup',
                            style: TextStyle(
                              color: Colors.purple,
                              fontSize: 14,
                              // softWrap: false,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const FavoritSaya(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple[900],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size(150, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.favorite, color: Colors.white),
                          label: const Text(
                            'Lihat Favorit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLocaleInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return FutureBuilder<DeskripsiProduct>(
      future: _futureProduct,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        } else if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }
        final product = snapshot.data!;
        final postingDateTime = DateTime.tryParse(product.postingDate);
        final isBaru =
            postingDateTime != null &&
            DateTime.now().difference(postingDateTime).inDays < 7;

        return Scaffold(
          backgroundColor: Colors.grey[100],
          appBar: AppBar(
            title: Text(
              product.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: Transaksi.primaryColor,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
            actions: [
              IconButton(
                icon: Icon(
                  _isFavorite
                      ? FontAwesomeIcons.solidHeart
                      : FontAwesomeIcons.heart,
                  color: _isFavorite ? Colors.red : Colors.white,
                ),
                onPressed:
                    _isLoadingFavorite ? null : () => _toggleFavorite(product),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                product.gambar.isNotEmpty
                    ? AspectRatio(
                        aspectRatio: 16 / 9,
                        child: CachedNetworkImage(
                          imageUrl: product.gambar[0],
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (context, url, error) => Image.asset(
                            'assets/images/placeholder.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      )
                    : AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.asset(
                          'assets/images/placeholder.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildCircleButton(
                        icon: FontAwesomeIcons.shoppingBasket,
                        onPressed: () => _showBuyProductDialog(product),
                      ),
                      _buildCircleButton(
                        icon: FontAwesomeIcons.shoppingCart,
                        onPressed: () async {
                          try {
                            await tambahKeKeranjang(product, 1);
                          } catch (e) {
                            print('Error adding to cart: $e');
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    product.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Rp ${NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0).format(product.price)}',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.purple[900],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isBaru)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.purple.shade700,
                                Colors.purple.shade900,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Baru',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Stok: ${product.stock}',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[900],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => Ulasan(product: product),
                        ),
                      );
                    },
                    child: const Text(
                      'Beri Rating dan Ulasan',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Informasi Produk',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        product.description,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[900],
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const Pesan()),
                      );
                    },
                    child: const Text(
                      'Ajukan Pertanyaan',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Keterangan Barang',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Spesifikasi',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(
                                width: 165,
                                child: Text(
                                  'Berat',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${product.weight} ${product.weightUnit}',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Detail Barang',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Builder(
                            builder: (context) {
                              print('Building Table with condition: ${product.condition}, postingDate: ${product.postingDate}, stock: ${product.stock}');
                              return Table(
                                columnWidths: const {
                                  0: FixedColumnWidth(165),
                                  1: FlexColumnWidth(),
                                },
                                children: [
                                  TableRow(
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 4),
                                        child: Text(
                                          'Kondisi',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          _translateCondition(product.condition),
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TableRow(
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 4),
                                        child: Text(
                                          'Tanggal Posting',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          postingDateTime != null
                                              ? DateFormat(
                                                  'EEEE, d MMMM yyyy',
                                                  'id_ID',
                                                ).format(postingDateTime)
                                              : 'Tanggal tidak tersedia',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TableRow(
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 4),
                                        child: Text(
                                          'Stok Tersedia',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          '${product.stock}',
                                          style: const TextStyle(
                                            color: Colors.black,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Pengiriman',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(
                                width: 165,
                                child: Text(
                                  'Metode',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  product.couriers.isNotEmpty
                                      ? product.couriers
                                          .map((c) => c.nama)
                                          .join(', ')
                                      : 'Tidak tersedia',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      shape: const CircleBorder(),
      elevation: 6,
      color: Colors.purple[900],
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(child: FaIcon(icon, color: Colors.white, size: 24)),
        ),
      ),
    );
  }
}