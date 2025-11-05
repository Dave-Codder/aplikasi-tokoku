
class TransaksiModel {
  final String namaProduk;
  final String gambar;
  final int quantity;
  final int harga;
  final int total;
  final String metodePembayaran;
  final String alamat;
  final String kurir;
  final String nomorPembayaran;
  final String statusPembayaran;
  final String statusPengiriman;
  final int? productId; // Made optional

  TransaksiModel({
    required this.namaProduk,
    required this.gambar,
    required this.quantity,
    required this.harga,
    required this.total,
    required this.metodePembayaran,
    required this.alamat,
    required this.kurir,
    required this.nomorPembayaran,
    required this.statusPembayaran,
    required this.statusPengiriman,
    this.productId, // Not required
  });

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    return TransaksiModel(
      namaProduk: json['nama_produk'] ?? '',
      gambar: json['gambar'] ?? '',
      quantity: json['jumlah'] ?? 0,
      harga: json['harga'] ?? 0,
      total: json['total'] ?? 0,
      metodePembayaran: json['metode_pembayaran'] ?? '-',
      alamat: json['alamat'] ?? '-',
      kurir: json['kurir'] ?? '-',
      nomorPembayaran: json['nomor_pembayaran'] ?? '',
      statusPembayaran: json['status_pembayaran'] ?? '-',
      statusPengiriman: json['status_pengiriman'] ?? '-',
      productId: json['product_id'],
    );
  }

  Map<String, dynamic> toItemJson() {
    return {
      'product_id': productId,
      'qty': quantity,
      'harga': harga,
    };
  }
}