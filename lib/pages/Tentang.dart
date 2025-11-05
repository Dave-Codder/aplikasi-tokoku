import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class Tentang extends StatelessWidget {
  const Tentang({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // bg-gray-50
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
          'Tentang Toko',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFamily: 'sans',
          ),
        ),
      ),

      body: Stack(
        children: [
          // Main content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Tokoku',
                    style: TextStyle(
                      color: Color(0xFF3F2373),
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            Colors
                                .grey, // Ganti dengan warna border yang diinginkan
                        width: 3.0,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/Tokoku.jpg',
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Versi 1',
                    style: TextStyle(
                      color: Color(0xFF3F2373),
                      fontSize: 22,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Build : 1',
                    style: TextStyle(
                      color: Color(0xFF4B5563), // text-gray-600
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const Text(
                    'Patch Version : 1',
                    style: TextStyle(
                      color: Color(0xFF4B5563),
                      fontSize: 16,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom blue circle
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 160, // w-40
              height: 160, // h-40
              decoration: const BoxDecoration(
                color: Color(0xFF3F2373), // bg-blue-500
                borderRadius: BorderRadius.only(topLeft: Radius.circular(160)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
