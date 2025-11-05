import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class TanyaBarang extends StatefulWidget {
  const TanyaBarang({
    Key? key,
    required this.userName,
    required this.messageContext,
    required this.chatId,
  }) : super(key: key);

  final String userName;
  final String? messageContext;
  final int? chatId;

  @override
  _TanyaBarangState createState() => _TanyaBarangState();
}

class _TanyaBarangState extends State<TanyaBarang> {
  final TextEditingController _messageController = TextEditingController();
  bool _isLoading = false;
  bool _isLoadingProducts = false;
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _products = [];
  String? _selectedProductName;
  int? _selectedProductId;
  final _scrollController = ScrollController();
  File? _selectedImage;

  // Warna untuk admin (putih) dan pengguna (hijau)
  static const Color primaryColor = Color(0xFF3B2A82);
  static const Color primaryColorDark = Color(0xFF2a1f6a);
  static const Color adminBg = Colors.white; // Ubah menjadi putih
  static const Color userBg = Color(0xFFD4EDDA); // Hijau untuk pengguna (kanan)
  static const Color adminText = Color.fromARGB(255, 0, 0, 0); // Teks admin
  static const Color userText = Color.fromARGB(255, 0, 0, 0); // Teks pengguna
  static const Color adminTime = Color(0xFF0A3D62); // Waktu admin
  static const Color userTime = Color(0xFF28A745); // Waktu pengguna

  final ImagePicker _picker = ImagePicker();
  final Dio _dio = Dio();
  static const int ADMIN_USER_ID = 1; // Ganti dengan ID admin yang sebenarnya

  // Timer untuk refresh otomatis
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    _fetchMessages();
    // Mulai timer untuk refresh otomatis setiap 5 detik
    _timer = Timer.periodic(const Duration(seconds: 0), (timer) {
      if (mounted) _fetchMessagesSilently(); // Gunakan metode tanpa loading
    });
  }

  @override
  void dispose() {
    _timer.cancel(); // Hentikan timer saat widget dihapus
    _scrollController.dispose();
    super.dispose();
  }

  // Mengambil daftar produk dari server
  Future<void> _fetchProducts() async {
    if (!mounted) return; // Cek jika widget masih mounted
    setState(() => _isLoadingProducts = true);
    final token = await _getToken();
    if (token == null) {
      if (mounted) setState(() => _isLoadingProducts = false);
      return;
    }

    try {
      final response = await _dio.get(
        '$BASE_URL/api/products',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        if (mounted) {
          setState(() {
            _products =
                List<Map<String, dynamic>>.from(data['data'] ?? []).map((
                  product,
                ) {
                  return {
                    'id': int.tryParse(product['id'].toString()) ?? 0,
                    'nama_produk': product['nama_produk'] as String,
                  };
                }).toList();
            _isLoadingProducts = false;
            if (_selectedProductName != null && _products.isNotEmpty) {
              final product = _products.firstWhere(
                (p) => p['nama_produk'] == _selectedProductName,
                orElse: () => _products.isNotEmpty ? _products[0] : {},
              );
              _selectedProductId = product['id'] as int?;
              _selectedProductName = product['nama_produk'] as String?;
            }
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoadingProducts = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal memuat produk: Status ${response.statusCode}',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingProducts = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat produk: $e')));
      }
    }
  }

  // Mengambil daftar pesan dari server (untuk aksi manual)
  Future<void> _fetchMessages() async {
    if (!mounted) return; // Cek jika widget masih mounted
    final token = await _getToken();
    if (token == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await _dio.get(
        '$BASE_URL/api/messages',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        if (mounted) {
          setState(() {
            _messages =
                List<Map<String, dynamic>>.from(data['data'] ?? [])
                    .map(
                      (msg) => {
                        'id': msg['id'],
                        'user_id': msg['user_id'],
                        'admin_id': msg['admin_id'],
                        'message': msg['message'],
                        'product_id': msg['product_id'],
                        'product_name': msg['product_name'],
                        'image_url': msg['image_url'],
                        'created_at': msg['created_at'],
                      },
                    )
                    .toList()
                    .reversed
                    .toList();
            _isLoading = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  _scrollController.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              }
            });
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal memuat pesan: Status ${response.statusCode}',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat pesan: $e')));
      }
    }
  }

  // Mengambil daftar pesan dari server (untuk refresh otomatis tanpa loading)
  Future<void> _fetchMessagesSilently() async {
    if (!mounted) return; // Cek jika widget masih mounted
    final token = await _getToken();
    if (token == null) return;

    try {
      final response = await _dio.get(
        '$BASE_URL/api/messages',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        if (mounted) {
          setState(() {
            _messages =
                List<Map<String, dynamic>>.from(data['data'] ?? [])
                    .map(
                      (msg) => {
                        'id': msg['id'],
                        'user_id': msg['user_id'],
                        'admin_id': msg['admin_id'],
                        'message': msg['message'],
                        'product_id': msg['product_id'],
                        'product_name': msg['product_name'],
                        'image_url': msg['image_url'],
                        'created_at': msg['created_at'],
                      },
                    )
                    .toList()
                    .reversed
                    .toList();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  _scrollController.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                );
              }
            });
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat pesan: $e')));
      }
    }
  }

  // Mengambil token dari SharedPreferences
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Mengirim pesan ke server
  Future<void> _sendMessage() async {
    if (!mounted) return; // Cek jika widget masih mounted
    if (_messageController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pesan tidak boleh kosong')),
        );
      }
      return;
    }

    final token = await _getToken();
    if (token == null) {
      if (mounted) Navigator.pushNamed(context, '/login');
      return;
    }

    final userId = await _getUserId();
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User ID tidak ditemukan, silakan login ulang'),
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      FormData formData = FormData.fromMap({
        'user_id': userId.toString(),
        'product_id': _selectedProductId?.toString() ?? '',
        'product_name': _selectedProductName ?? 'Tidak ada',
        'message': _messageController.text,
      });

      if (_selectedImage != null) {
        formData.files.add(
          MapEntry('image', await MultipartFile.fromFile(_selectedImage!.path)),
        );
      }

      final response = await _dio.post(
        '$BASE_URL/api/messages',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (response.statusCode == 201) {
        if (mounted) {
          _messageController.clear();
          setState(() => _selectedImage = null);
          await _fetchMessages();
        }
      } else {
        throw Exception('Gagal mengirim pesan: ${response.data}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengirim pesan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Menghapus riwayat pesan
  Future<void> _deleteMessageHistory() async {
    if (!mounted) return; // Cek jika widget masih mounted
    final token = await _getToken();
    if (token == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Silakan login terlebih dahulu')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await _dio.delete(
        '$BASE_URL/api/messages',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            _messages = [];
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Riwayat pesan dihapus')),
          );
        }
      } else {
        throw Exception(
          'Gagal menghapus riwayat: Status ${response.statusCode}',
        );
      }
    } on DioError catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String errorMessage = 'Gagal menghapus riwayat: ${e.message}';
        if (e.response != null) {
          errorMessage =
              e.response?.data['message'] ?? 'Terjadi kesalahan server';
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus riwayat: $e')));
      }
    }
  }

  // Memilih gambar dari galeri
  Future<void> _pickImage() async {
    if (!mounted) return; // Cek jika widget masih mounted
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: primaryColor,
        leading: IconButton(
          icon: const FaIcon(
            FontAwesomeIcons.arrowLeft,
            color: Colors.white,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Tanya Barang',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _isLoading ? null : () => _fetchMessages(),
            tooltip: 'Segarkan',
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.white),
            onPressed: _isLoading ? null : _deleteMessageHistory,
            tooltip: 'Hapus Riwayat',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: FutureBuilder<int?>(
                  future: _getUserId(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final userId = snapshot.data;
                    return SingleChildScrollView(
                      controller: _scrollController,
                      reverse: true,
                      child: Column(
                        children: [
                          if (_messages.isEmpty)
                            const Center(child: Text('Belum ada pesan')),
                          ..._messages
                              .map((msg) => _buildMessageBubble(msg, userId))
                              .toList(),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  if (_selectedImage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Image.file(
                        _selectedImage!,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _isLoadingProducts
                                ? const Center(
                                  child: CircularProgressIndicator(),
                                )
                                : DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  value: _selectedProductName,
                                  hint: const Text('Pilih Produk (opsional)'),
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: null,
                                      child: Text('Tidak ada'),
                                    ),
                                    ..._products.map<DropdownMenuItem<String>>((
                                      product,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: product['nama_produk'] as String,
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: Text(
                                            product['nama_produk'] as String,
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                        ),
                                        onTap: () {
                                          if (mounted) {
                                            setState(() {
                                              _selectedProductId =
                                                  product['id'] as int?;
                                              _selectedProductName =
                                                  product['nama_produk']
                                                      as String;
                                            });
                                          }
                                        },
                                      );
                                    }).toList(),
                                  ],
                                  onChanged: (value) {
                                    if (mounted) {
                                      setState(() {
                                        _selectedProductName = value;
                                        _selectedProductId =
                                            value == null
                                                ? null
                                                : int.tryParse(
                                                      _products
                                                          .firstWhere(
                                                            (p) =>
                                                                p['nama_produk'] ==
                                                                value,
                                                          )['id']
                                                          .toString(),
                                                    ) ??
                                                    0;
                                      });
                                    }
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _messageController,
                              decoration: InputDecoration(
                                hintText: 'Tulis pesan Anda',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                  ),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                  ),
                                  borderSide: BorderSide(
                                    color: primaryColor,
                                    width: 2,
                                  ),
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 18,
                                color: Color(0xFF4B5563),
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Column(
                          children: [
                            Container(
                              height: 48,
                              width: 48,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: primaryColor,
                                border: Border(
                                  left: BorderSide(color: primaryColorDark),
                                ),
                              ),
                              child: IconButton(
                                icon: const FaIcon(
                                  FontAwesomeIcons.camera,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                onPressed: _isLoading ? null : _pickImage,
                                tooltip: 'Unggah Foto',
                              ),
                            ),
                            Container(
                              height: 48,
                              width: 48,
                              decoration: BoxDecoration(
                                color: primaryColor,
                                borderRadius: const BorderRadius.only(
                                  topRight: Radius.circular(16),
                                  bottomRight: Radius.circular(16),
                                ),
                              ),
                              child: IconButton(
                                icon: const FaIcon(
                                  FontAwesomeIcons.paperPlane,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                onPressed:
                                    _isLoading
                                        ? null
                                        : () async {
                                          if (mounted) await _sendMessage();
                                        },
                                tooltip: 'Send',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Membuat gelembung pesan
  Widget _buildMessageBubble(Map<String, dynamic> msg, int? userId) {
    final isAdminMessage = msg['admin_id'] != null;
    final senderId = msg['user_id'] ?? msg['admin_id'];
    final productName = msg['product_name'] as String? ?? 'Tidak ada';
    final createdAt = msg['created_at'] as String?;
    final formattedTime =
        createdAt != null
            ? DateFormat('HH:mm').format(
              DateTime.parse(createdAt).toUtc().add(const Duration(hours: 7)),
            )
            : 'N/A';
    final imageUrl = msg['image_url'] as String?;
    String fullImageUrl =
        imageUrl != null && imageUrl.isNotEmpty
            ? Uri.parse(
              BASE_URL,
            ).resolve(Uri.encodeFull(imageUrl)).toString()
            : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
      child: Align(
        alignment:
            isAdminMessage ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            color: isAdminMessage ? adminBg : userBg,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(12),
              topRight: const Radius.circular(12),
              bottomLeft:
                  isAdminMessage
                      ? const Radius.circular(0)
                      : const Radius.circular(12),
              bottomRight:
                  isAdminMessage
                      ? const Radius.circular(12)
                      : const Radius.circular(0),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment:
                isAdminMessage
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
            children: [
              if (productName != 'Tidak ada')
                Text(
                  'Produk: $productName',
                  style: TextStyle(
                    color: isAdminMessage ? adminText : userText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (productName != 'Tidak ada') const SizedBox(height: 4),
              if (imageUrl != null && imageUrl.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: fullImageUrl,
                      placeholder:
                          (context, url) => const CircularProgressIndicator(),
                      errorWidget:
                          (context, url, error) =>
                              const Text('Gagal memuat gambar'),
                      width: 150,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              Text(
                msg['message'] ?? 'Pesan tidak tersedia',
                style: TextStyle(
                  color: isAdminMessage ? adminText : userText,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formattedTime,
                style: TextStyle(
                  color: isAdminMessage ? adminTime : userTime,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Mengambil user ID dari SharedPreferences
  Future<int?> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');
    if (userId == null) {
      print('Error: user_id not found in SharedPreferences');
    } else {
      print('User ID retrieved: $userId');
    }
    return userId;
  }
}
