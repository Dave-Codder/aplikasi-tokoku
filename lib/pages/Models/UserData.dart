class UserData {
  final int id;
  final String name;
  final String email;
  final double saldo;
  final int jumlahTransaksi;

  UserData({
    required this.id,
    required this.name,
    required this.email,
    required this.saldo,
    required this.jumlahTransaksi,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      saldo: (json['saldo'] as num?)?.toDouble() ?? 0.0,
      jumlahTransaksi: (json['jumlahTransaksi'] as num?)?.toInt() ?? 0,
    );
  }
}
