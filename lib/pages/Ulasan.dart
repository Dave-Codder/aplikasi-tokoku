import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:tokoku_app/pages/DeskripsiProduk.dart';

class Ulasan extends StatefulWidget {
  final DeskripsiProduct product; // model produk, sesuaikan dengan yang kamu punya

  const Ulasan({Key? key, required this.product}) : super(key: key);

  @override
  _UlasanState createState() => _UlasanState();
}

class Review {
  final String userName;
  final String text;
  final int rating;
  final bool isAnonymous;
  final DateTime date;

  Review({
    required this.userName,
    required this.text,
    required this.rating,
    required this.isAnonymous,
    required this.date,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      userName: json['userName'] ?? 'Anonim',
      text: json['text'] ?? '',
      rating: json['rating'] ?? 0,
      isAnonymous: json['isAnonymous'] ?? false,
      date: DateTime.tryParse(json['date'] ?? DateTime.now().toIso8601String()) ??
          DateTime.now(),
    );
  }
}

class _UlasanState extends State<Ulasan> {
  bool isAnonymous = false;
  int _currentRating = 0;
  final TextEditingController reviewController = TextEditingController();
  late Future<List<Review>> _reviewsFuture;

  @override
  void initState() {
    super.initState();
    _reviewsFuture = fetchReviews(widget.product.productId); // Simulasi pengambilan ulasan
  }

  @override
  void dispose() {
    reviewController.dispose();
    super.dispose();
  }

  // Simulasi fungsi untuk mengambil ulasan dari backend
  Future<List<Review>> fetchReviews(int productId) async {
    // Placeholder: Ganti dengan panggilan API nyata
    await Future.delayed(const Duration(seconds: 1)); // Simulasi delay
    return [
      Review(
        userName: 'User1',
        text: 'Produk ini sangat bagus, kualitasnya terjamin!',
        rating: 4,
        isAnonymous: false,
        date: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Review(
        userName: 'Anonim',
        text: 'Pengiriman cepat, tapi packaging bisa diperbaiki.',
        rating: 3,
        isAnonymous: true,
        date: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final gambarUtama =
        (product.gambar.isNotEmpty)
            ? product.gambar[0]
            : 'https://www.google.com/url?sa=i&url=https%3A%2F%2Fsimple.wikipedia.org%2Fwiki%2FFile%3ADialog-error-round.svg&psig=AOvVaw0dWgfIy-VbY3xF-kMmiwZm&ust=1748835691082000&source=images&cd=vfe&opi=89978449&ved=0CBQQjRxqFwoTCPiW3OOmz40DFQAAAAAdAAAAABAE';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(product.title, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF3F2373),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // Product Card
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: product.gambar[0],
                    placeholder:
                        (context, url) => const CircularProgressIndicator(),
                    errorWidget:
                        (context, url, error) => const Icon(Icons.error),
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    product.title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Rating label
            Text(
              'Rating Produk',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),

            // Star rating (bisa dikembangkan jadi interaktif)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _currentRating = index + 1;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FaIcon(
                      FontAwesomeIcons.solidStar,
                      color:
                          index < _currentRating
                              ? Colors.amber
                              : Colors.grey[300],
                      size: 32,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),

            // Ulasan Anda
            Text(
              'Ulasan Anda',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reviewController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Tulis ulasan disini',
                hintStyle: TextStyle(color: Colors.grey[600]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 24),

            // Anonim toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Sembunyikan identitas saya (Anonim)',
                    style: TextStyle(color: Colors.black, fontSize: 16),
                  ),
                ),
                Switch(
                  value: isAnonymous,
                  onChanged: (value) {
                    setState(() {
                      isAnonymous = value;
                    });
                  },
                  activeColor: Colors.purple[900],
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: Colors.grey[300],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              onPressed: () {
                final reviewText = reviewController.text.trim();

                if (reviewText.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ulasan tidak boleh kosong')),
                  );
                  return;
                }

                // Contoh data ulasan yang bisa kamu kirim ke backend atau simpan local:
                final ulasanData = {
                  'productId': product.productId,
                  'review': reviewText,
                  'rating': _currentRating,
                  'isAnonymous': isAnonymous,
                  // kalau ada user, bisa tambahkan identitas user jika !isAnonymous
                };

                // TODO: Kirim ulasanData ke backend / simpan ke database
                print('Ulasan dikirim: $ulasanData');

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ulasan berhasil dikirim')),
                );

                setState(() {
                  reviewController.clear();
                  _currentRating = 0;
                  isAnonymous = false;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[900],
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'KIRIM ULASAN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Daftar Ulasan dari Pengguna Lain
            Text(
              'Ulasan Pengguna Lain',
              style: TextStyle(color: Colors.grey[600], fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Review>>(
              future: _reviewsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('Belum ada ulasan'));
                }

                final reviews = snapshot.data!;
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reviews.length,
                  itemBuilder: (context, index) {
                    final review = reviews[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    review.isAnonymous ? 'Anonim' : review.userName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('dd/MM/yyyy').format(review.date),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: List.generate(5, (i) {
                                  return Icon(
                                    FontAwesomeIcons.solidStar,
                                    size: 16,
                                    color: i < review.rating ? Colors.amber : Colors.grey[300],
                                  );
                                }),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                review.text,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}