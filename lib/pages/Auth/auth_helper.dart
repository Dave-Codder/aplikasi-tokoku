import 'package:shared_preferences/shared_preferences.dart';

Future<String?> getToken() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('token');
}

Future<int?> getUserId() async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getInt('user_id');
  if (userId == null) {
    print('ID pengguna tidak tersedia di SharedPreferences');
  } else {
    print('ID pengguna ditemukan: $userId');
  }
  return userId;
} 
