import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(TopupSaldoApp());

class TopupSaldoApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Topup Saldo',
      debugShowCheckedModeBanner: false,
      home: TopupSaldoPage(),
    );
  }
}

class TopupSaldoPage extends StatelessWidget {
  final String totalTransfer = 'Rp20.000';
  final String bankName = 'BCA';
  final String accountName = 'Dave';
  final String accountNumber = '12';
  final String bankLogoUrl =
      'https://storage.googleapis.com/a1aa/image/850a3d27-44cf-4b44-217e-63f87c61e6b0.jpg';

  void copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Disalin ke clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Color(0xFF3B2F82),
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: () {
            // Aksi tutup
          },
        ),
        title: Text(
          'Topup Saldo',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Silahkan lakukan pembayaran ke rekening dibawah. Klik untuk copy nomor rekening.',
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            SizedBox(height: 24),
            Text(
              'Total Transfer',
              style: TextStyle(color: Colors.grey[500], fontSize: 18),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Text(
                  totalTransfer,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5B7E0A),
                  ),
                ),
                SizedBox(width: 10),
                IconButton(
                  icon: Icon(Icons.copy, color: Color(0xFF3B2F82), size: 24),
                  onPressed: () => copyToClipboard(context, totalTransfer),
                ),
              ],
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(blurRadius: 4, color: Colors.black12)],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    'Bank',
                    ': $bankName',
                    trailing: Image.network(bankLogoUrl, height: 20, width: 60),
                  ),
                  SizedBox(height: 8),
                  _buildInfoRow('Atas Nama', ': $accountName'),
                  SizedBox(height: 8),
                  _buildInfoRow('No. Rekening', ': $accountNumber'),
                ],
              ),
            ),
            SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                // Aksi konfirmasi pembayaran
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF3B2F82),
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Center(
                child: Text(
                  'KONFIRMASI PEMBAYARAN',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
            ),
            SizedBox(height: 24),
            Center(
              child: Text(
                'TOPUP DENGAN JUMLAH LAIN',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Widget? trailing}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: TextStyle(color: Colors.grey[500])),
        ),
        Expanded(child: Text(value, style: TextStyle(color: Colors.grey[700]))),
        if (trailing != null) trailing,
      ],
    );
  }
}
