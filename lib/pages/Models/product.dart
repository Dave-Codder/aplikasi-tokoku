import 'package:tokoku_app/pages/URL/constants.dart';

class Category {
  final int id;
  final String nama;
  final String slug;
  final String? deskripsi;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Category({
    required this.id,
    required this.nama,
    required this.slug,
    this.deskripsi,
    this.createdAt,
    this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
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
  final Category category;
  final List<String> gambar;
  final List<String> jenisPengirimanList;
  final List<Map<String, dynamic>> couriers;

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
    required this.category,
    required this.gambar,
    required this.jenisPengirimanList,
    required this.couriers,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    // Gambar: array string (relatif), client prefix BASE_URL/storage/
    List<String> parseImages(dynamic gambarData) {
      if (gambarData is List) {
        return gambarData
            .where((img) => img != null && img.toString().isNotEmpty)
            .map((img) => img.toString().startsWith('http')
                ? img.toString()
                : '$BASE_URL/storage/${img.toString()}')
            .toList();
      }
      return ['https://via.placeholder.com/150'];
    }

    // Jenis pengiriman: bisa array atau string kosong
    List<String> parseJenisPengiriman(dynamic jenis) {
      if (jenis is List) {
        return jenis.map((e) => e.toString()).toList();
      }
      return [];
    }

    return Product(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      namaProduk: json['nama_produk']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      harga: json['harga'] is num ? json['harga'].toDouble() : double.tryParse(json['harga']?.toString() ?? '') ?? 0.0,
      kategoriId: json['kategori_id'] is int ? json['kategori_id'] : int.tryParse(json['kategori_id']?.toString() ?? '') ?? 0,
      stok: json['stok'] is int ? json['stok'] : int.tryParse(json['stok']?.toString() ?? '') ?? 0,
      stokUnit: json['stok_unit']?.toString() ?? 'item',
      berat: json['berat'] is num ? json['berat'].toDouble() : double.tryParse(json['berat']?.toString() ?? '') ?? 0.0,
      beratUnit: json['berat_unit']?.toString() ?? 'g',
      kondisi: json['kondisi']?.toString() ?? 'new',
      deskripsi: json['deskripsi']?.toString() ?? '',
      jenisPengiriman: (json['jenis_pengiriman'] is List)
          ? (json['jenis_pengiriman'] as List).join(', ')
          : (json['jenis_pengiriman']?.toString() ?? ''),
      tglPosting: DateTime.tryParse(json['tgl_posting']?.toString() ?? '') ?? DateTime.now(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? '') ?? DateTime.now(),
      category: json['category'] != null
          ? Category.fromJson(json['category'])
          : Category(id: 0, nama: '', slug: '', deskripsi: '', createdAt: null, updatedAt: null),
      gambar: parseImages(json['gambar']),
      jenisPengirimanList: parseJenisPengiriman(json['jenis_pengiriman']),
      couriers: (json['couriers'] as List?)
              ?.map((e) => e is Map ? Map<String, dynamic>.from(e) : <String, dynamic>{})
              .toList() ??
          [],
    );
  }
}