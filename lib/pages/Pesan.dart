import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:tokoku_app/pages/TanyaBarang.dart'; // Assume this page exists for detail chat
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/URL/constants.dart'; // Assume for getToken

class Pesan extends StatefulWidget {
  const Pesan({super.key});

  @override
  _PesanState createState() => _PesanState();
}

class _PesanState extends State<Pesan> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  bool _isModalOpen = false;
  List<Map<String, dynamic>> chats = [];
  String? userName;
  String? selectedContext; // For context (kendala, pesanan, barang)
  late Timer _timer; // For real-time refresh

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    _fetchChats();
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) _fetchChats();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _nameController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserName() async {
    // Fetch user name from API or SharedPreferences
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$BASE_URL/api/user/info'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() => userName = data['name'] ?? 'Pengguna');
    } else {
      setState(() => userName = 'Pengguna');
    }
    _nameController.text = userName ?? '';
  }

  Future<void> _fetchChats() async {
    final token = await getToken();
    final response = await http.get(
      Uri.parse('$BASE_URL/api/messages'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (mounted) {
        setState(
          () => chats = List<Map<String, dynamic>>.from(data['data'] ?? []),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memuat pesan')));
      }
    }
  }

  void _openNameModal() {
    setState(() => _isModalOpen = true);
  }

  void _closeModal() {
    setState(() => _isModalOpen = false);
  }

  Future<void> _sendMessage() async {
    final newName = _nameController.text.trim();
    final message = _messageController.text.trim();
    final messageContext = selectedContext;
    if (newName.isEmpty || message.isEmpty || messageContext == null) {
      ScaffoldMessenger.of(
        this.context,
      ).showSnackBar(const SnackBar(content: Text('Lengkapi semua field')));
      return;
    }

    final token = await getToken();
    final response = await http.post(
      Uri.parse('$BASE_URL/api/messages'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': newName,
        'context': messageContext,
        'message': message,
      }),
    );
    if (response.statusCode == 201) {
      setState(() {
        userName = newName;
        _isModalOpen = false;
      });
      _messageController.clear();
      selectedContext = null;
      _fetchChats(); // Refresh daftar pesan
      // Navigate to TanyaBarang with context
      Navigator.push(
        this.context,
        MaterialPageRoute(
          builder:
              (context) => TanyaBarang(
                userName: newName,
                messageContext: messageContext,
                chatId: null,
              ),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        this.context,
      ).showSnackBar(const SnackBar(content: Text('Gagal mengirim pesan')));
    }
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
          'Chat Admin',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body:
          chats.isEmpty
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.network(
                        'https://storage.googleapis.com/a1aa/image/e963d81e-6391-4ea4-9aab-97c6305c55d6.jpg',
                        width: 112,
                        height: 112,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Klik tombol "+" untuk memulai diskusi',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  final createdAtRaw = chat['created_at'];
                  DateTime? createdAt;
                  if (createdAtRaw is String) {
                    createdAt = DateTime.tryParse(createdAtRaw);
                  } else if (createdAtRaw is int) {
                    // If backend returns epoch seconds or millis
                    createdAt = DateTime.fromMillisecondsSinceEpoch(
                      createdAtRaw.toString().length > 10
                          ? createdAtRaw
                          : createdAtRaw * 1000,
                    );
                  }
                  final date =
                      createdAt == null
                          ? '-'
                          : DateFormat('dd/MM/yyyy').format(createdAt);
                  return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const Icon(Icons.chat, color: Colors.blue),
                      title: Text(
                        '${chat['name'] ?? 'Pengguna'}: ${chat['message'] ?? 'Pesan'}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Konteks: ${chat['context'] ?? 'Tidak ada'} - $date',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => TanyaBarang(
                                  userName: chat['name'] ?? 'Pengguna',
                                  chatId: chat['id'] as int?,
                                  messageContext: chat['context'] as String?,
                                ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6B21A8),
        onPressed: _openNameModal,
        child: const Icon(Icons.add, size: 32),
      ),
      bottomSheet:
          _isModalOpen
              ? Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Nama Anda',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        hintText: 'Masukkan nama Anda',
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedContext,
                      decoration: InputDecoration(
                        labelText: 'Konteks Pesan',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'kendala',
                          child: Text('Kendala'),
                        ),
                        DropdownMenuItem(
                          value: 'pesanan',
                          child: Text('Pesanan'),
                        ),
                        DropdownMenuItem(
                          value: 'barang',
                          child: Text('Barang'),
                        ),
                      ],
                      onChanged:
                          (value) => setState(() => selectedContext = value),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        labelText: 'Pesan Anda',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        hintText: 'Masukkan pesan Anda',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _closeModal,
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _sendMessage,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6B21A8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Kirim Pesan',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
              : null,
    );
  }
}
