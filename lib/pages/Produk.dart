import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:tokoku_app/pages/Models/UserData.dart';
import 'package:tokoku_app/pages/DeskripsiProduk.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // Untuk format saldo

class Produk extends StatefulWidget {
  const Produk({super.key});

  @override
  _ProdukState createState() => _ProdukState();
}

class Category {
  final int id;
  final String nama;
  final String slug;
  final String? deskripsi;
  final DateTime createdAt;
  final DateTime updatedAt;

  Category({
    required this.id,
    required this.nama,
    required this.slug,
    this.deskripsi,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id:
          json['id'] is int
              ? json['id']
              : int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      createdAt: DateTime.parse(
        json['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        json['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }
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
      nama: json['name']?.toString() ?? json['nama']?.toString() ?? '',
      deskripsi:
          json['description']?.toString() ?? json['deskripsi']?.toString(),
    );
  }
}

class Product {
  final int id;
  final String namaProduk;
  final String slug;
  final double harga;
  final int kategoriId;
  final int stok;
  final String stokUnit;
  final double berat;
  final String beratUnit;
  final String kondisi;
  final String deskripsi;
  final String jenisPengiriman;
  final DateTime tglPosting;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int createdBy;
  final int? updatedBy;
  final Category category;
  final List<String> gambar;
  final List<Courier> couriers;

  Product({
    required this.id,
    required this.namaProduk,
    required this.slug,
    required this.harga,
    required this.kategoriId,
    required this.stok,
    required this.stokUnit,
    required this.berat,
    required this.beratUnit,
    required this.kondisi,
    required this.deskripsi,
    required this.jenisPengiriman,
    required this.tglPosting,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    this.updatedBy,
    required this.category,
    required this.gambar,
    required this.couriers,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    print('Parsing Product JSON: $json');

    // Parse images - handle both relative paths and full URLs
    List<String> parseImages(dynamic gambarData) {
      if (gambarData == null) return [];

      List<String> images = [];
      if (gambarData is List) {
        for (var img in gambarData) {
          if (img == null) continue;
          String imgStr = img.toString();

          // If already full URL, use as-is
          if (imgStr.startsWith('http://') || imgStr.startsWith('https://')) {
            images.add(imgStr);
          }
          // If relative path, prefix with BASE_URL/storage
          else if (imgStr.isNotEmpty) {
            images.add('$BASE_URL/storage/$imgStr');
          }
        }
      }

      // If no images, add placeholder
      if (images.isEmpty) {
        images.add('https://via.placeholder.com/150');
      }

      return images;
    }

    return Product(
      id:
          json['id'] is int
              ? json['id']
              : int.tryParse(json['id'].toString()) ?? 0,
      namaProduk: json['nama_produk']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      harga:
          json['harga'] is num
              ? json['harga'].toDouble()
              : double.tryParse(json['harga'].toString()) ?? 0.0,
      kategoriId:
          json['kategori_id'] is int
              ? json['kategori_id']
              : int.tryParse(json['kategori_id'].toString()) ?? 0,
      stok:
          json['stok'] is int
              ? json['stok']
              : int.tryParse(json['stok'].toString()) ?? 0,
      stokUnit: json['stok_unit']?.toString() ?? 'item',
      berat:
          json['berat'] is num
              ? json['berat'].toDouble()
              : double.tryParse(json['berat'].toString()) ?? 0.0,
      beratUnit: json['berat_unit']?.toString() ?? 'g',
      kondisi: json['kondisi']?.toString() ?? 'new',
      deskripsi: json['deskripsi']?.toString() ?? '',
      jenisPengiriman:
          (json['jenis_pengiriman'] as List?)
              ?.map((e) => e.toString())
              .join(', ') ??
          '',
      tglPosting:
          DateTime.tryParse(json['tgl_posting'] ?? '') ?? DateTime.now(),
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? '') ?? DateTime.now(),
      createdBy:
          json['created_by'] is int
              ? json['created_by']
              : int.tryParse(json['created_by'].toString()) ?? 0,
      updatedBy:
          json['updated_by'] != null
              ? int.tryParse(json['updated_by'].toString())
              : null,
      category:
          json['category'] != null
              ? Category.fromJson(json['category'])
              : Category(
                id: 0,
                nama: 'Uncategorized',
                slug: 'uncategorized',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ),
      gambar: parseImages(json['gambar']),
      couriers:
          (json['couriers'] as List?)
              ?.map((courier) => Courier.fromJson(courier))
              .toList() ??
          [],
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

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

  @override
  Widget build(BuildContext context) {
    // Determine if this is a digital product (Digiflazz) or physical product
    final bool isDigital = product.berat == 0 && product.couriers.isEmpty;
    final bool isPhysical = product.berat > 0 || product.couriers.isNotEmpty;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          print('Produk diklik: id = ${product.id}');
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DeskripsiProduk(productId: product.id),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child:
                      product.gambar.isNotEmpty
                          ? CachedNetworkImage(
                            imageUrl: product.gambar[0],
                            height: 120,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            placeholder:
                                (context, url) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                            errorWidget: (context, url, error) {
                              print(
                                'Error memuat gambar: $error, URL: ${product.gambar[0]}',
                              );
                              return Container(
                                height: 120,
                                width: double.infinity,
                                color: Colors.grey[200],
                                child: const Icon(
                                  Icons.image_not_supported,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                              );
                            },
                            cacheManager: CacheManager(
                              Config(
                                'imageCache',
                                stalePeriod: const Duration(days: 7),
                                maxNrOfCacheObjects: 100,
                              ),
                            ),
                          )
                          : Container(
                            height: 120,
                            width: double.infinity,
                            color: Colors.grey[200],
                            child: const Icon(
                              Icons.image,
                              size: 60,
                              color: Colors.grey,
                            ),
                          ),
                ),
                // Badge for digital products (Digiflazz)
                if (isDigital)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.cloud_download,
                            size: 12,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'DIGITAL',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Badge for physical products (Manual Admin)
                if (isPhysical)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.inventory_2,
                            size: 12,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'FISIK',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.namaProduk,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    NumberFormat.currency(
                      locale: 'id_ID',
                      symbol: 'Rp ',
                      decimalDigits: 0,
                    ).format(product.harga),
                    style: const TextStyle(
                      color: Color(0xFF3F2373),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        isDigital ? Icons.inventory_2 : Icons.store,
                        size: 12,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Stok: ${product.stok} ${product.stokUnit}',
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  // Show weight only for physical products
                  if (isPhysical) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.scale, size: 12, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          'Berat: ${product.berat} ${product.beratUnit}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 12,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Kondisi: ${_translateCondition(product.kondisi)}',
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  // Show couriers only for physical products
                  if (isPhysical && product.couriers.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.local_shipping,
                          size: 12,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Kurir: ${product.couriers.map((c) => c.nama).join(', ')}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Show digital product info
                  if (isDigital) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.flash_on, size: 12, color: Colors.blue[600]),
                        const SizedBox(width: 4),
                        Text(
                          'Proses Otomatis & Instan',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                  // Show category
                  if (product.category.nama.isNotEmpty &&
                      product.category.nama != 'Uncategorized') ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.category, size: 12, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            product.category.nama,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProdukState extends State<Produk> with AutomaticKeepAliveClientMixin {
  List<Product> _products = [];
  List<Product> _allProducts = [];
  String? _selectedCategory;
  bool _isGridView = true;
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _currentPage = 1;
  Timer? _debounce;
  late Future<UserData?> _userData;
  int _totalItems = 0;
  bool _allItemsLoaded = false;

  // Add a refresh controller
  Future<void> _handleRefresh() async {
    if (_isLoading) return; // Prevent multiple refresh calls

    List<Product> currentProducts = List.from(
      _products,
    ); // Keep current products as backup

    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _allItemsLoaded = false;
    });

    try {
      final newProducts = await fetchProducts();
      if (!mounted) return; // Check if widget is still mounted

      if (newProducts.isNotEmpty) {
        setState(() {
          _products = newProducts;
          _allProducts = newProducts;
          _isLoading = false;
        });
      } else {
        setState(() {
          // Restore previous products if we got an empty list
          _products = currentProducts;
          _allProducts = currentProducts;
          _isLoading = false;
        });
        // Show message only if we failed to get new products
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada produk baru tersedia'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error refreshing products: $e');
      if (!mounted) return;

      setState(() {
        // Restore previous products on error
        _products = currentProducts;
        _allProducts = currentProducts;
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat produk. Silakan coba lagi.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _userData = fetchUserData();
    fetchProducts()
        .then((products) {
          setState(() {
            _products = products;
            _allProducts = products;
            _isLoading = false;
            print('Products fetched: ${_products.length}');
          });
        })
        .catchError((e) {
          print('Error fetching products: $e');
          setState(() {
            _isLoading = false;
          });
        });

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 100 &&
          !_isLoadingMore &&
          !_allItemsLoaded) {
        loadMoreProducts();
      }
    });

    _searchController.addListener(() {
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), () {
        final query = _searchController.text.trim();
        if (query != _searchQuery) {
          setState(() {
            _searchQuery = query;
            _products =
                query.isEmpty
                    ? _allProducts
                    : _allProducts
                        .where(
                          (p) => p.namaProduk.toLowerCase().contains(
                            query.toLowerCase(),
                          ),
                        )
                        .toList();
            print(
              'Search query: $_searchQuery, Filtered products: ${_products.length}',
            );
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Nama A-Z'),
                onTap: () {
                  setState(() {
                    _products.sort(
                      (a, b) => a.namaProduk.compareTo(b.namaProduk),
                    );
                  });
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Nama Z-A'),
                onTap: () {
                  setState(() {
                    _products.sort(
                      (a, b) => b.namaProduk.compareTo(a.namaProduk),
                    );
                  });
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Harga Tertinggi'),
                onTap: () {
                  setState(() {
                    _products.sort((a, b) => b.harga.compareTo(a.harga));
                  });
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('Harga Terendah'),
                onTap: () {
                  setState(() {
                    _products.sort((a, b) => a.harga.compareTo(b.harga));
                  });
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<List<Product>> fetchProducts({int page = 1}) async {
    final url = Uri.parse('$BASE_URL/api/products?page=$page&limit=10');
    try {
      final headers = {
        'Accept': 'application/json',
        ...await _maybeAuthHeader(),
      };

      final response = await http
          .get(url, headers: headers)
          .timeout(const Duration(seconds: 10));

      print('API Response Status: ${response.statusCode}');
      print('API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        List<dynamic> productList = [];

        if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is List) {
            productList = decoded['data'] as List;
            _totalItems =
                (decoded['total'] ??
                        decoded['total_items'] ??
                        productList.length)
                    as int;
          } else if (decoded['items'] is List) {
            productList = decoded['items'] as List;
            _totalItems =
                (decoded['total'] ??
                        decoded['total_items'] ??
                        productList.length)
                    as int;
          }
        } else if (decoded is List) {
          productList = decoded;
          _totalItems = productList.length;
        }

        // Ensure we have valid products before clearing the current list
        final List<Product> parsedProducts = [];
        for (var item in productList) {
          try {
            if (item != null && item is Map<String, dynamic>) {
              parsedProducts.add(Product.fromJson(item));
            }
          } catch (e) {
            print('Error parsing individual product: $e');
            // Continue to next product if one fails
          }
        }

        print('Successfully parsed ${parsedProducts.length} products');
        return parsedProducts;
      }

      print('Non-200 response: ${response.statusCode}');
      return []; // Return empty list on error to maintain current state
    } catch (e) {
      print('Error fetching products: $e');
      return []; // Return empty list to maintain current state
    }
  }

  Future<Map<String, String>> _maybeAuthHeader() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null && token.isNotEmpty) {
        return {'Authorization': 'Bearer $token'};
      }
    } catch (_) {}
    return {};
  }

  Future<void> loadMoreProducts() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final newProducts = await fetchProducts(page: _currentPage + 1);
      if (newProducts.isEmpty || _products.length >= _totalItems) {
        setState(() {
          _allItemsLoaded = true;
          _isLoadingMore = false;
        });
      } else {
        // Tambahkan hanya item baru berdasarkan id
        final uniqueNewProducts =
            newProducts
                .where(
                  (newProduct) =>
                      !_allProducts.any(
                        (existingProduct) =>
                            existingProduct.id == newProduct.id,
                      ),
                )
                .toList();
        if (uniqueNewProducts.isEmpty) {
          setState(() {
            _allItemsLoaded = true;
            _isLoadingMore = false;
          });
        } else {
          setState(() {
            _products.addAll(uniqueNewProducts);
            _allProducts.addAll(uniqueNewProducts);
            _currentPage++; // Tambah page hanya jika ada data baru
            _isLoadingMore = false;
          });
        }
      }
    } catch (e) {
      print('Error loading more products: $e');
      setState(() => _isLoadingMore = false);
    }
  }

  Future<UserData?> fetchUserData() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final uri = Uri.parse('$BASE_URL/api/user/info?t=$timestamp');
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      debugPrint('fetchUserData() dipanggil');
      debugPrint('Token dari SharedPreferences: $token');

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
          'Cache-Control': 'no-cache',
        },
      );

      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final userData = UserData.fromJson(data);

        await prefs.setInt('user_id', userData.id);
        await prefs.setString('user_name', userData.name);
        await prefs.setString('user_email', userData.email);
        await prefs.setInt('saldo', userData.saldo.toInt());
        await prefs.setInt('jumlahTransaksi', userData.jumlahTransaksi);

        return userData;
      } else if (response.statusCode == 403) {
        debugPrint('Akses ditolak (403): ${response.body}');
        throw Exception('Akses ditolak (403). Silakan login kembali.');
      } else {
        debugPrint('Gagal mengambil user info: ${response.statusCode}');
        throw Exception('Gagal mengambil data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Exception fetching user data: $e');
      return null;
    }
  }

  Future<List<dynamic>> fetchUserOrders(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      // Gunakan endpoint yang benar
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/orders?user_id=$userId'),
            headers:
                token != null
                    ? {
                      'Authorization': 'Bearer $token',
                      'Accept': 'application/json',
                    }
                    : {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);

        // Handle berbagai format response
        if (decoded is List) return decoded;
        if (decoded is Map<String, dynamic>) {
          if (decoded.containsKey('data') && decoded['data'] is List) {
            return decoded['data'] as List<dynamic>;
          }
        }
        return [];
      } else {
        debugPrint(
          'fetchUserOrders error: ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e, st) {
      debugPrint('Error fetching orders: $e\n$st');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: FutureBuilder<UserData?>(
            future: _userData,
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (userSnapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Error: ${userSnapshot.error}'),
                      ElevatedButton(
                        onPressed:
                            () => setState(() => _userData = fetchUserData()),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                );
              } else if (!userSnapshot.hasData || userSnapshot.data == null) {
                return const Center(
                  child: Text('Tidak ada data akun tersedia'),
                );
              } else {
                final userData = userSnapshot.data!;
                return FutureBuilder<List<dynamic>>(
                  future: fetchUserOrders(userData.id),
                  builder: (context, orderSnapshot) {
                    if (orderSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (orderSnapshot.hasError) {
                      return Center(
                        child: Text('Error: ${orderSnapshot.error}'),
                      );
                    } else {
                      final orders = orderSnapshot.data!;
                      final saldo = NumberFormat.currency(
                        locale: 'id_ID',
                        symbol: 'Rp. ',
                        decimalDigits: 0,
                      ).format(userData.saldo); // Format saldo dengan ribuan
                      final transactionCount = orders.length.toString();

                      return Row(
                        children: [
                          Expanded(
                            child: _overviewCard(
                              title: 'Saldo',
                              value: saldo,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _overviewCard(
                              title: 'Transaksi',
                              value: transactionCount,
                              color: const Color(0xFF6B7ED9),
                            ),
                          ),
                        ],
                      );
                    }
                  },
                );
              }
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: _selectedCategory,
                      hint: const Text(
                        'Pilih Kategori',
                        style: TextStyle(fontSize: 14),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: null,
                          child: Text('Semua', style: TextStyle(fontSize: 14)),
                        ),
                        DropdownMenuItem(
                          value: 'Terbaru',
                          child: Text(
                            'Terbaru',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Terlama',
                          child: Text(
                            'Terlama',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Harga Tertinggi',
                          child: Text(
                            'Harga Tertinggi',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'Harga Terendah',
                          child: Text(
                            'Harga Terendah',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _selectedCategory = val;
                          if (val == null) {
                            _products = _allProducts;
                          } else if (val == 'Terbaru') {
                            _products =
                                _allProducts..sort(
                                  (a, b) => b.createdAt.compareTo(a.createdAt),
                                );
                          } else if (val == 'Terlama') {
                            _products =
                                _allProducts..sort(
                                  (a, b) => a.createdAt.compareTo(b.createdAt),
                                );
                          } else if (val == 'Harga Tertinggi') {
                            _products =
                                _allProducts
                                  ..sort((a, b) => b.harga.compareTo(a.harga));
                          } else if (val == 'Harga Terendah') {
                            _products =
                                _allProducts
                                  ..sort((a, b) => a.harga.compareTo(b.harga));
                          }
                        });
                      },
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      style: const TextStyle(fontSize: 14, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _iconButton(
                    Icons.grid_view,
                    _isGridView ? Colors.pink : const Color(0xFF3F2372),
                    () => setState(() => _isGridView = true),
                  ),
                  _iconButton(
                    Icons.list,
                    !_isGridView ? Colors.pink : const Color(0xFF3F2372),
                    () => setState(() => _isGridView = false),
                  ),
                  _iconButton(
                    Icons.filter_list,
                    const Color(0xFF3F2372),
                    () => _showSortOptions(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF3F2372),
                  ),
                  suffixIcon:
                      _searchQuery.isNotEmpty
                          ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Color(0xFF3F2372),
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _products = _allProducts;
                              });
                            },
                          )
                          : const Icon(Icons.edit, color: Color(0xFF3F2372)),
                  hintText: 'Cari Produk',
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 16,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: RefreshIndicator(
              onRefresh: _handleRefresh,
              child:
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _products.isEmpty
                      ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.refresh,
                                color: Color(0xFF3F2373),
                                size: 32,
                              ),
                              onPressed: _handleRefresh,
                            ),
                            const SizedBox(height: 8),
                            const Text("Produk tidak ditemukan"),
                          ],
                        ),
                      )
                      : _isGridView
                      ? GridView.builder(
                        controller: _scrollController,
                        itemCount: _products.length + (_isLoadingMore ? 1 : 0),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.6,
                            ),
                        itemBuilder: (context, index) {
                          if (index == _products.length && _isLoadingMore) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (index == _products.length && _allItemsLoaded) {
                            return const Center(
                              child: Text(
                                "Semua item sudah ditampilkan",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }
                          return ProductCard(product: _products[index]);
                        },
                      )
                      : ListView.builder(
                        controller: _scrollController,
                        itemCount: _products.length + (_isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == _products.length && _isLoadingMore) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (index == _products.length && _allItemsLoaded) {
                            return const Center(
                              child: Text(
                                "Semua item sudah ditampilkan",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          }
                          return ProductCard(product: _products[index]);
                        },
                      ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _iconButton(IconData icon, Color color, VoidCallback onPressed) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(icon: Icon(icon, color: color), onPressed: onPressed),
    );
  }

  Widget _overviewCard({
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
