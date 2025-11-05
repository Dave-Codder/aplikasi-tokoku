import 'package:flutter/foundation.dart';

// ===================================================================
// KONFIGURASI SERVER
// ===================================================================

// 1. Alamat IP untuk server produksi (saat aplikasi sudah live)
const String _productionApiHost =
    'https://api.tokoku.com'; // <-- Ganti dengan domain asli Anda nanti

// 2. Alamat IP PC/Laptop Anda di jaringan lokal (Wi-Fi/LAN)
//    Gunakan ini untuk testing di perangkat fisik (HP).
//    Cara cek IP: Buka CMD/Terminal, ketik `ipconfig` (Windows) atau `ifconfig` (Mac/Linux).
const String _localApiHost =
    ' 192.168.100.166'; // <-- Cukup ubah di sini jika IP Anda berubah

/// `BASE_URL` akan secara otomatis menentukan alamat server yang benar
/// berdasarkan mode aplikasi (Debug/Release) dan platform (Emulator/Fisik).
String get BASE_URL {
  // Jika aplikasi dalam mode RILIS (produksi), selalu gunakan server produksi.
  if (kReleaseMode) {
    return _productionApiHost;
  }

  // Jika aplikasi dalam mode DEBUG (development).
  const String port = '8080'; // Port dari `php artisan serve`

  // Jika berjalan di Emulator Android, gunakan IP khusus `10.0.2.2`
  // yang akan terhubung ke `localhost` PC Anda.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:$port';
  }

  // Jika berjalan di perangkat fisik, web, atau platform lain,
  // gunakan IP lokal yang sudah Anda definisikan di atas.
  return 'http://$_localApiHost:$port';
}

// Reference model: ibm-granite/granite-3.3-8b-instruct
const bool REPLICATE_ENABLED = true; // set to true to use Replicate
const String REPLICATE_API_BASE = 'https://api.replicate.com';
// IMPORTANT: Do NOT hardcode secrets. Provide at runtime via --dart-define.
// Example run:
// flutter run --dart-define=REPLICATE_API_TOKEN=your_token_here
// flutter build apk --release --dart-define=REPLICATE_API_TOKEN=your_token_here
const String REPLICATE_API_TOKEN = String.fromEnvironment(
  'REPLICATE_API_TOKEN',
  defaultValue: '',
); // Authorization: Token <token>
const String REPLICATE_MODEL_OWNER = 'ibm-granite';
const String REPLICATE_MODEL_NAME = 'granite-3.3-8b-instruct';
