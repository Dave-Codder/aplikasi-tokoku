import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart'; // Untuk format mata uang
import 'package:intl/date_symbol_data_local.dart'; // Untuk inisialisasi locale
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/TopUp.dart'; // Impor halaman TopUp
import 'package:tokoku_app/pages/URL/constants.dart';

class RiwayatSaldo extends StatefulWidget {
  const RiwayatSaldo({super.key});

  @override
  State<RiwayatSaldo> createState() => _RiwayatSaldoState();
}

class _RiwayatSaldoState extends State<RiwayatSaldo> {
  bool isMutasiSelected = true;
  late Future<List<dynamic>> _mutasiFuture;
  late Future<List<dynamic>> _topupFuture;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting(
      'id_ID',
      null,
    ); // Inisialisasi locale untuk format tanggal
    _mutasiFuture = fetchMutasi();
    _topupFuture = fetchTopup();
  }

  Future<List<dynamic>> fetchMutasi() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan.');
    }

    final response = await http.get(
      Uri.parse('$BASE_URL/api/transactions'),
      headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      },
    );

    print('Mutasi Status Code: ${response.statusCode}');
    print('Mutasi Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data is List ? data : [];
    } else {
      throw Exception('Gagal memuat mutasi: ${response.statusCode}');
    }
  }

  Future<List<dynamic>> fetchTopup() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan.');
    }

    final response = await http.get(
      Uri.parse('$BASE_URL/api/topup/history'),
      headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      },
    );

    print('Topup Status Code: ${response.statusCode}');
    print('Topup Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data is List ? data : [];
    } else {
      throw Exception('Gagal memuat top-up: ${response.statusCode}');
    }
  }

  void toggleTab(bool isMutasi) {
    setState(() {
      isMutasiSelected = isMutasi;
    });
  }

  Widget _buildMutasiContent() {
    return FutureBuilder<List<dynamic>>(
      future: _mutasiFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Tidak ada riwayat mutasi.'));
        }

        final mutasi = snapshot.data!;
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: mutasi.length,
          itemBuilder: (context, index) {
            final transaction = mutasi[index];
            final amountStr = transaction['amount']?.toString() ?? '0';
            final amount =
                double.tryParse(amountStr.replaceAll(',', '')) ??
                0.0; // Konversi aman ke double
            final isIncome = amount >= 0;
            final formattedAmount =
                isIncome
                    ? '+ Rp${NumberFormat.decimalPattern('id').format(amount)}'
                    : '- Rp${NumberFormat.decimalPattern('id').format(amount.abs())}';
            final balanceStr = transaction['balance']?.toString() ?? '0';
            final balance =
                double.tryParse(balanceStr.replaceAll(',', '')) ?? 0.0;
            return _buildTransaction(
              time: DateFormat(
                'dd MMMM yyyy / HH:mm z',
                'id_ID',
              ).format(DateTime.parse(transaction['created_at'])),
              isIncome: isIncome,
              description:
                  transaction['description'] ?? 'Transaksi dengan saldo',
              amount: formattedAmount,
              balanceCalculation:
                  "Saldo sebelum: Rp${NumberFormat.decimalPattern('id').format(balance - amount.abs())} | Saldo setelah: Rp${NumberFormat.decimalPattern('id').format(balance)}",
            );
          },
        );
      },
    );
  }

  Widget _buildTopUpContent() {
    return FutureBuilder<List<dynamic>>(
      future: _topupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3F2E8E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const TopUp()),
                    );
                  },
                  child: const Text(
                    "TOPUP SALDO",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(child: Text('Tidak ada riwayat top-up.')),
            ],
          );
        }

        final topups = snapshot.data!;
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F2E8E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TopUp()),
                  );
                },
                child: const Text(
                  "TOPUP SALDO",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: topups.length,
              itemBuilder: (context, index) {
                final topup = topups[index];
                return _buildTransactionCard(
                  tanggal: DateFormat(
                    'dd MMMM yyyy / HH:mm z',
                    'id_ID',
                  ).format(DateTime.parse(topup['created_at'])),
                  jumlah:
                      'Rp${NumberFormat.decimalPattern('id').format(double.parse(topup['amount'].toString().replaceAll(',', '')))}',
                  status: topup['status'] ?? 'Tidak Diketahui',
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildTransaction({
    required String time,
    required bool isIncome,
    required String description,
    required String amount,
    required String balanceCalculation,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1)),
        ],
        color: Colors.white,
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Chip(
                    backgroundColor: Colors.grey.shade200,
                    label: Text(
                      time,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Chip(
                  backgroundColor:
                      isIncome ? Colors.green.shade100 : Colors.red.shade100,
                  label: Text(
                    "Transaksi",
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isIncome ? Colors.green : Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    description,
                    style: const TextStyle(fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    amount,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isIncome ? Colors.green : Colors.red,
                    ),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  backgroundColor: Colors.grey.shade200,
                  label: const Text(
                    "info...",
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ),
                Flexible(
                  child: Chip(
                    backgroundColor: Colors.grey.shade200,
                    label: Text(
                      balanceCalculation,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard({
    required String tanggal,
    required String jumlah,
    required String status,
  }) {
    Color statusColor;
    switch (status) {
      case 'Berhasil':
        statusColor = Colors.green;
        break;
      case 'Menunggu Verifikasi':
      case 'Diproses':
        statusColor = Colors.orange;
        break;
      case 'Gagal':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRow("Tanggal", tanggal),
          _buildRow("Jumlah", jumlah, highlight: true),
          _buildRow("Status", status, isPrimary: true, textColor: statusColor),
        ],
      ),
    );
  }

  Widget _buildRow(
    String label,
    String value, {
    bool highlight = false,
    bool isPrimary = false,
    Color? textColor,
  }) {
    final effectiveTextColor =
        textColor ??
        (highlight
            ? const Color(0xFF7AA22F)
            : isPrimary
            ? const Color(0xFF3F2E8E)
            : Colors.grey.shade600);

    final fontWeight =
        highlight || isPrimary ? FontWeight.bold : FontWeight.normal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text(label)),
          const Text(": "),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: effectiveTextColor,
                fontWeight: fontWeight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B2A82),
        leading: IconButton(
          icon: const FaIcon(
            FontAwesomeIcons.arrowLeft,
            color: Colors.white,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Riwayat Saldo & Top up Saya',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
      ),
      body: Column(
        children: [
          // Tabs
          Container(
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => toggleTab(true),
                    child: Column(
                      children: [
                        Text(
                          "MUTASI",
                          style: TextStyle(
                            color:
                                isMutasiSelected ? Colors.black : Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isMutasiSelected)
                          const Divider(
                            color: Color(0xFF3F2E8E),
                            thickness: 2,
                            height: 2,
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => toggleTab(false),
                    child: Column(
                      children: [
                        Text(
                          "TOPUP",
                          style: TextStyle(
                            color:
                                !isMutasiSelected ? Colors.black : Colors.grey,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!isMutasiSelected)
                          const Divider(
                            color: Color(0xFF3F2E8E),
                            thickness: 2,
                            height: 2,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Main Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child:
                  isMutasiSelected
                      ? _buildMutasiContent()
                      : _buildTopUpContent(),
            ),
          ),
        ],
      ),
    );
  }
}
