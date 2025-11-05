import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:tokoku_app/pages/Auth/auth_helper.dart';
import 'package:tokoku_app/pages/URL/constants.dart';
import 'package:intl/intl.dart'; // For date formatting

class Notifikasi extends StatefulWidget {
  const Notifikasi({super.key});

  @override
  _NotifikasiState createState() => _NotifikasiState();
}

class _NotifikasiState extends State<Notifikasi> {
  bool isLoading = true;
  List<dynamic> notifications = [];
  final ScrollController _scrollController = ScrollController();
  int _unreadCount = 0;
  bool _isFetchingMore = false; // Tambahkan flag untuk infinite scroll

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchNotifications({bool refresh = false}) async {
    if ((isLoading && !refresh) || _isFetchingMore) return;
    if (refresh) {
      setState(() {
        isLoading = true;
        notifications = [];
      });
    } else {
      setState(() => _isFetchingMore = true);
    }
    final token = await getToken();
    if (token == null) {
      _showErrorSnackBar('Token tidak valid, silakan login ulang.');
      setState(() {
        isLoading = false;
        _isFetchingMore = false;
      });
      return;
    }

    try {
      final response = await http
          .get(
            Uri.parse('$BASE_URL/api/notifications?unread_only=${!refresh}'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['data'] is List) {
          final newNotifications = data['data'] as List<dynamic>;
          setState(() {
            if (refresh) {
              notifications = newNotifications;
            } else {
              notifications.addAll(newNotifications.where((n) => !notifications.any((existing) => existing['id'] == n['id'])));
            }
            _unreadCount = notifications.where((n) => n['dibaca'] == false).length;
            isLoading = false;
            _isFetchingMore = false;
          });
        } else {
          throw Exception('Data notifikasi tidak dalam format yang benar: ${data['message'] ?? 'Unknown error'}');
        }
      } else {
        throw Exception('Gagal memuat notifikasi: Status ${response.statusCode}, ${response.body}');
      }
    } catch (e) {
      print('Fetch notification failed: $e');
      setState(() {
        isLoading = false;
        _isFetchingMore = false;
      });
      _showErrorSnackBar('Gagal memuat notifikasi: $e');
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent && !_isFetchingMore && !isLoading) {
      _fetchNotifications(refresh: false);
    }
  }

  Future<void> _markAsRead(int id) async {
    final token = await getToken();
    if (token == null) {
      _showErrorSnackBar('Token tidak valid, silakan login ulang.');
      return;
    }

    setState(() => isLoading = true);
    try {
      final response = await http
          .post(
            Uri.parse('$BASE_URL/api/notifications/$id/mark-read'),
            headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['message'] == 'Notification marked as read') {
          setState(() {
            final notification = notifications.firstWhere((n) => n['id'] == id, orElse: () => null);
            if (notification != null) {
              notification['dibaca'] = true;
              _unreadCount = notifications.where((n) => n['dibaca'] == false).length;
            }
          });
          _fetchNotifications(refresh: true); // Refresh untuk sinkronisasi
        } else {
          throw Exception('Unexpected response: ${data['message']}');
        }
      } else {
        throw Exception('Gagal menandai notifikasi: Status ${response.statusCode}, ${response.body}');
      }
    } catch (e) {
      print('Failed to mark as read: $e');
      _showErrorSnackBar('Gagal menandai notifikasi sebagai dibaca: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _refreshNotifications() async {
    await _fetchNotifications(refresh: true);
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Icon _getIconForType(String? type) {
    switch (type) {
      case 'login':
        return const Icon(Icons.login, color: Colors.blue);
      case 'transaction':
        return const Icon(Icons.shopping_cart, color: Colors.green);
      case 'transaction_update':
        return const Icon(Icons.update, color: Colors.orange);
      case 'message':
        return const Icon(Icons.message, color: Colors.purple);
      default:
        return const Icon(Icons.notifications, color: Colors.blue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B2A82),
        leading: IconButton(
          icon: const FaIcon(FontAwesomeIcons.arrowLeft, color: Colors.white, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifikasi Saya',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
        actions: [
          if (_unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Badge(
                label: Text(_unreadCount.toString()),
                child: IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _refreshNotifications,
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _refreshNotifications,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshNotifications,
        child: isLoading && notifications.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : notifications.isEmpty
                ? Column(
                    children: [
                      const Spacer(),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.network(
                            'https://storage.googleapis.com/a1aa/image/378b4183-9d43-4a7e-eb15-6d28cd9c69d0.jpg',
                            width: 150,
                            height: 150,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const Icon(Icons.error, size: 150, color: Colors.grey),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Tidak ada notifikasi',
                            style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Periksa kembali nanti!',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                      const Spacer(),
                    ],
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length + (isLoading || _isFetchingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == notifications.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final notification = notifications[index];
                      final isUnread = notification['dibaca'] == false;
                      final timestamp = notification['dibuka_pada'] != null
                          ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(notification['dibuka_pada']))
                          : 'Belum dibaca';

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        color: isUnread ? Colors.yellow[50] : Colors.white,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: _getIconForType(notification['tipe']),
                          title: Text(
                            notification['judul'] ?? 'Notifikasi',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                              color: isUnread ? Colors.black87 : Colors.black54,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                notification['konten'] ?? 'Tidak ada detail',
                                style: const TextStyle(fontSize: 14),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                timestamp,
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                          trailing: isUnread
                              ? IconButton(
                                  icon: const Icon(Icons.done_all, color: Colors.green),
                                  onPressed: () => _markAsRead(notification['id']),
                                  tooltip: 'Tandai sebagai Dibaca',
                                )
                              : null,
                          onTap: () {
                            if (isUnread) _markAsRead(notification['id']);
                            // Tambahkan logika navigasi jika diperlukan
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}