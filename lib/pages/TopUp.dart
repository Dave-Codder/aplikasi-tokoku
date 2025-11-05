import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart'; // Untuk format mata uang
import 'package:shared_preferences/shared_preferences.dart'; // Diimpor untuk SharedPreferences
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/Models/UserData.dart'; // Pastikan model UserData ada
import 'package:tokoku_app/pages/URL/constants.dart';

class TopUp extends StatelessWidget {
  const TopUp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const TopupSaldoPage();
  }
}

const List<String> quickNominals = [
  'Rp20.000',
  'Rp50.000',
  'Rp100.000',
  'Rp150.000',
  'Rp200.000',
  'Rp250.000',
];

const List<String> paymentMethods = [
  'Transfer Bank',
  'E-Wallet',
  'Kartu Kredit',
];

class TopupSaldoPage extends StatefulWidget {
  const TopupSaldoPage({super.key});

  @override
  _TopupSaldoPageState createState() => _TopupSaldoPageState();
}

class _TopupSaldoPageState extends State<TopupSaldoPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedNominal;
  String? _selectedPaymentMethod;
  final _amountController = TextEditingController();
  XFile? _proofImage;
  final ImagePicker _picker = ImagePicker();
  late Future<UserData> _userDataFuture;

  @override
  void initState() {
    super.initState();
    _userDataFuture = fetchUserData();
  }

  Future<UserData> fetchUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null || token.isEmpty) {
      throw Exception('Token tidak ditemukan. Mengarahkan ke login.');
    }

    final response = await http.get(
      Uri.parse('$BASE_URL/api/user/info'),
      headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Accept': 'application/json',
      },
    );

    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return UserData.fromJson(data);
    } else {
      throw Exception(
        'Gagal mengambil user info: ${response.statusCode} - ${response.body}',
      );
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _proofImage = pickedFile;
      });
    }
  }

  Future<void> _submitTopup() async {
    if (_formKey.currentState!.validate() && _proofImage != null) {
      final token = await getToken();
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$BASE_URL/api/topup'),
      );
      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });
      request.fields['amount'] = _amountController.text.replaceAll('.', '');
      request.fields['payment_method'] = _selectedPaymentMethod ?? '';
      request.files.add(
        await http.MultipartFile.fromPath('proof_image', _proofImage!.path),
      );

      try {
        final response = await request.send();
        final respStr = await response.stream.bytesToString();
        if (response.statusCode == 201) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permintaan top-up berhasil dikirim')),
          );
          Navigator.pop(context);
        } else {
          throw Exception('Gagal mengirim top-up: $respStr');
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan pilih gambar bukti pembayaran')),
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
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
          'Top Up Saldo',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Saldo Anda', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 4),
              FutureBuilder<UserData>(
                future: _userDataFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Text(
                      'Memuat saldo...',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF5B7E00),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return const Text(
                      'Rp0',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF5B7E00),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Text(
                      'Rp0',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF5B7E00),
                      ),
                    );
                  }
                  final userData = snapshot.data!;
                  return Text(
                    NumberFormat.currency(
                      locale: 'id_ID',
                      symbol: 'Rp ',
                      decimalDigits: 0,
                    ).format(userData.saldo),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF5B7E00),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              const Text('Jumlah Topup', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  hintText: 'Masukkan jumlah topup',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF3B2A8D),
                      width: 2,
                    ),
                  ),
                  prefixText: 'Rp ',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Jumlah topup wajib diisi';
                  if (int.tryParse(value.replaceAll('.', '')) == null ||
                      int.parse(value.replaceAll('.', '')) <= 0) {
                    return 'Jumlah harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              const Text('Nominal Cepat', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children:
                    quickNominals
                        .map(
                          (nominal) => ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _amountController.text = nominal
                                    .replaceAll('Rp', '')
                                    .replaceAll('.', '');
                                _selectedNominal = nominal;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  _selectedNominal == nominal
                                      ? const Color(0xFF2E1E7E)
                                      : Colors.grey[300],
                              foregroundColor:
                                  _selectedNominal == nominal
                                      ? Colors.white
                                      : Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              elevation: 0,
                            ),
                            child: Text(nominal),
                          ),
                        )
                        .toList(),
              ),
              const SizedBox(height: 24),
              const Text('Metode Pembayaran', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedPaymentMethod,
                hint: const Text('Pilih metode pembayaran'),
                items:
                    paymentMethods
                        .map(
                          (method) => DropdownMenuItem(
                            value: method,
                            child: Text(method),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPaymentMethod = value;
                  });
                },
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF3B2A8D),
                      width: 2,
                    ),
                  ),
                ),
                validator:
                    (value) =>
                        value == null
                            ? 'Metode pembayaran wajib dipilih'
                            : null,
              ),
              const SizedBox(height: 24),
              const Text('Bukti Pembayaran', style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      _proofImage == null
                          ? const Center(
                            child: Text('Pilih gambar bukti pembayaran'),
                          )
                          : Image.file(
                            File(_proofImage!.path),
                            fit: BoxFit.cover,
                          ),
                ),
              ),
              const SizedBox(height: 24),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitTopup,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E1E7E),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: const Text(
                    'KIRIM PERMINTAAN TOPUP',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
