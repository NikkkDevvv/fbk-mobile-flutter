import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'semua_fasilitas_screen.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  int _currentFacilityIndex = 0;
  late PageController _pageController;
  String _customerName = 'Memuat...';
  bool _isLoading = true;

  final String _baseUrl = 'GANTI API NYA';

  List<Map<String, dynamic>> activeUsages = [];
  List<Map<String, dynamic>> facilities = [];

  final List<Color> _cardColors = [
    const Color(0xFFE67E22),
    const Color(0xFF2980B9),
    const Color(0xFF8E44AD),
    const Color(0xFF27AE60),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.85);
    _fetchHomeData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchHomeData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'ngrok-skip-browser-warning': '69420',
      };

      final userRes = await http.get(
        Uri.parse('$_baseUrl/user'),
        headers: headers,
      );
      print('User Response Status: ${userRes.statusCode}');
      print('User Response Body: ${userRes.body}');

      if (userRes.statusCode == 200) {
        final userData = jsonDecode(userRes.body);
        setState(() {
          _customerName =
              userData['name'] ??
              (userData['data'] != null
                  ? userData['data']['name']
                  : 'Mahasiswa');
        });
      }

      final fasRes = await http.get(
        Uri.parse('$_baseUrl/fasilitas'),
        headers: headers,
      );
      print('Fasilitas Response Status: ${fasRes.statusCode}');
      print('Fasilitas Response Body: ${fasRes.body}');

      if (fasRes.statusCode == 200) {
        final fasData = jsonDecode(fasRes.body);
        final List fasList = fasData['data'] ?? fasData;
        final String domainUrl = _baseUrl.replaceAll('/api', '');

        setState(() {
          facilities = List.generate(fasList.length, (index) {
            final item = fasList[index];
            String rawImage = item['image'] ?? '';

            if (rawImage.isNotEmpty && !rawImage.startsWith('http')) {
              if (rawImage.startsWith('/')) rawImage = rawImage.substring(1);
              if (!rawImage.startsWith('storage/'))
                rawImage = 'storage/$rawImage';
              rawImage = '$domainUrl/$rawImage';
            }

            print('Generated Image URL untuk ${item['name']}: $rawImage');

            return {
              'name': item['name'] ?? 'Fasilitas',
              'status': 'Tersedia',
              'image': rawImage,
              'color': _cardColors[index % _cardColors.length],
            };
          });
        });
      }
    } catch (e) {
      print('Terjadi Crash System: $e');
      setState(() {
        _customerName = 'Mode Debug';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/img/bg-kampus.jpeg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Container(color: const Color(0xFF1A1A1A)),
                ),
              ),
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                  child: Container(color: Colors.black.withOpacity(0.5)),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Halo, Selamat Datang',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _customerName,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Di Fasilitas Booking Kampus',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFFFB703),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.notifications_none,
                                color: Colors.white,
                              ),
                              onPressed: () {},
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _isLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: CircularProgressIndicator(
                                color: Color(0xFFFFB703),
                              ),
                            ),
                          )
                        : activeUsages.isEmpty
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Text(
                                'Belum ada aktivitas fasilitas',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24.0,
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  childAspectRatio: 0.60,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 16,
                                ),
                            itemCount: activeUsages.length,
                            itemBuilder: (context, index) {
                              final item = activeUsages[index];
                              return Column(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      item['user'],
                                      style: const TextStyle(
                                        color: Color(0xFFFFB703),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item['facility'],
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Fasilitas',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111111),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SemuaFasilitasScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'Lihat semua',
                    style: TextStyle(
                      color: Color(0xFFFFB703),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(color: Color(0xFF111111)),
                  ),
                )
              : facilities.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text(
                      'Data fasilitas belum ditambahkan',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 170,
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() {
                            _currentFacilityIndex = index;
                          });
                        },
                        itemCount: facilities.length,
                        itemBuilder: (context, index) {
                          final item = facilities[index];
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8.0),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: item['color'],
                              borderRadius: BorderRadius.circular(16),
                              image: item['image'].toString().isNotEmpty
                                  ? DecorationImage(
                                      image: NetworkImage(
                                        item['image'],
                                        headers: {
                                          'ngrok-skip-browser-warning': '69420',
                                        },
                                      ),
                                      fit: BoxFit.cover,
                                      colorFilter: ColorFilter.mode(
                                        Colors.black.withOpacity(0.5),
                                        BlendMode.darken,
                                      ),
                                    )
                                  : DecorationImage(
                                      image: const NetworkImage(
                                        'https://www.transparenttextures.com/patterns/cubes.png',
                                      ),
                                      fit: BoxFit.cover,
                                      colorFilter: ColorFilter.mode(
                                        Colors.black.withOpacity(0.1),
                                        BlendMode.dstIn,
                                      ),
                                    ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item['status'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item['name'],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    height: 1.2,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        facilities.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentFacilityIndex == index ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _currentFacilityIndex == index
                                ? const Color(0xFFFFB703)
                                : Colors.grey[300],
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
