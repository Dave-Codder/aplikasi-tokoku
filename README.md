# Tokoku App 🛒

Aplikasi e-commerce mobile yang dibangun dengan Flutter untuk platform Android dan iOS.

## 📱 Fitur Utama

- **Autentikasi Pengguna**: Login dan registrasi akun
- **Katalog Produk**: Telusuri dan cari produk
- **Keranjang Belanja**: Tambah, ubah, dan hapus produk dari keranjang
- **Manajemen Pesanan**: Lacak status pesanan dan riwayat transaksi
- **Profil Pengguna**: Kelola informasi akun, alamat pengiriman, dan favorit
- **Top Up Saldo**: Sistem top-up dan manajemen saldo pengguna
- **AI Chat**: Fitur chat dengan AI assistant
- **Ulasan & Rating**: Beri ulasan produk dan baca review pengguna lain
- **Notifikasi**: Pemberitahuan real-time untuk pesanan dan promosi
- **Tanya Barang**: Komunikasi langsung dengan penjual

## 🛠️ Teknologi

- **Framework**: Flutter 3.7.2+
- **Language**: Dart
- **State Management**: Provider
- **HTTP Client**: Dio
- **Image Handling**: Image Picker, Image Cropper, Cached Network Image
- **UI Components**: Font Awesome Flutter, Awesome Dialog
- **Local Storage**: Shared Preferences
- **Internationalization**: intl

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  font_awesome_flutter: ^10.7.0
  http: any
  shared_preferences: any
  awesome_dialog: any
  cached_network_image: ^3.3.1
  flutter_cache_manager: ^3.3.1
  image_picker: any
  image_cropper: ^9.1.0
  flutter_launcher_icons: ^0.14.4
  intl: ^0.20.2
  provider: ^6.1.5
  flutter_native_splash: ^2.3.6
  dio: ^5.8.0
  timer_builder: ^2.0.0
```

## 🚀 Instalasi

### Prasyarat

- Flutter SDK (3.7.2 atau lebih baru)
- Dart SDK
- Android Studio / Xcode (untuk iOS)
- Git

### Langkah Instalasi

1. Clone repository:
```bash
git clone https://github.com/Dave-Codder/aplikasi-tokoku.git
cd aplikasi-tokoku
```

2. Install dependencies:
```bash
flutter pub get
```

3. Jalankan aplikasi:
```bash
# Untuk Android/iOS emulator atau device yang terhubung
flutter run

# Untuk platform tertentu
flutter run -d chrome          # Web
flutter run -d android          # Android
flutter run -d ios              # iOS (hanya di macOS)
flutter run -d windows          # Windows Desktop
```

### Menyediakan Secrets (API Token)

Jangan menyimpan API key/token di source code. Gunakan `--dart-define`:

```powershell
# Contoh menjalankan aplikasi dengan Replicate API token
flutter run --dart-define=REPLICATE_API_TOKEN=your_token_here

# Contoh build release Android
flutter build apk --release --dart-define=REPLICATE_API_TOKEN=your_token_here
```

Token akan dibaca di `lib/pages/URL/constants.dart` melalui `String.fromEnvironment('REPLICATE_API_TOKEN')`.

## 📂 Struktur Proyek

```
lib/
├── main.dart                   # Entry point aplikasi
├── pages/                      # Halaman-halaman aplikasi
│   ├── Auth/                  # Autentikasi (Login, Register)
│   ├── Models/                # Model data
│   ├── URL/                   # Konfigurasi API endpoint
│   ├── MainPage.dart          # Halaman utama dengan bottom navigation
│   ├── Utama.dart             # Home/landing page
│   ├── Produk.dart            # Daftar produk
│   ├── DeskripsiProduk.dart   # Detail produk
│   ├── KeranjangBelanja.dart  # Shopping cart
│   ├── DetailBeli.dart        # Checkout process
│   ├── Transaksi.dart         # Transaction history
│   ├── Profil.dart            # User profile
│   ├── TopUp.dart             # Top-up saldo
│   ├── AIChat.dart            # AI chat assistant
│   ├── Notifikasi.dart        # Notifications
│   └── ...                    # Dan halaman lainnya
└── Test UI.html               # UI testing reference
```

## 🔧 Konfigurasi

### Android

Ubah konfigurasi di `android/app/build.gradle` sesuai kebutuhan:
- `applicationId`
- `minSdkVersion` (minimum: 21)
- `targetSdkVersion`

### iOS

Ubah konfigurasi di `ios/Runner/Info.plist` untuk permissions:
- Camera access
- Photo library access
- Location (jika diperlukan)

### App Icon

Generate app icons menggunakan:
```bash
flutter pub run flutter_launcher_icons
```

### Splash Screen

Generate splash screen menggunakan:
```bash
flutter pub run flutter_native_splash:create
```

## 🧪 Testing

Jalankan unit tests:
```bash
flutter test
```

## 📱 Build

### Android APK
```bash
flutter build apk --release
```

### Android App Bundle (untuk Play Store)
```bash
flutter build appbundle --release
```

### iOS (hanya di macOS)
```bash
flutter build ios --release
```

### Windows Desktop
```bash
flutter build windows --release
```

## 📄 Lisensi

Proyek ini dibuat untuk keperluan pembelajaran dan pengembangan.

## 👨‍💻 Developer

- **GitHub**: [Dave-Codder](https://github.com/Dave-Codder)

## 🤝 Kontribusi

Kontribusi, issues, dan feature requests sangat diterima!

## 📞 Kontak

Jika ada pertanyaan atau saran, silakan buka issue di repository ini.

---

Dibuat dengan ❤️ menggunakan Flutter
