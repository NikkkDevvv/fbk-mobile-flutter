import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SemuaFasilitasScreen extends StatefulWidget {
  const SemuaFasilitasScreen({super.key});

  @override
  State<SemuaFasilitasScreen> createState() => _SemuaFasilitasScreenState();
}

class _SemuaFasilitasScreenState extends State<SemuaFasilitasScreen> {
  List<Map<String, dynamic>> allFacilities = [];
  List<Map<String, dynamic>> filteredFacilities = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  final String _baseUrl = 'GANTI API NYA';

  @override
  void initState() {
    super.initState();
    _fetchFacilities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchFacilities() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$_baseUrl/fasilitas'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        final List dataList = resData['data'] ?? [];
        final String domainUrl = _baseUrl.replaceAll('/api', '');

        setState(() {
          allFacilities = List.generate(dataList.length, (index) {
            final item = dataList[index];

            final List activeBookings = item['bookings'] ?? [];
            final bool isOccupied = activeBookings.isNotEmpty;

            String rawImage = item['image'] ?? '';
            if (rawImage.isNotEmpty && !rawImage.startsWith('http')) {
              if (rawImage.startsWith('/')) rawImage = rawImage.substring(1);
              if (!rawImage.startsWith('storage/'))
                rawImage = 'storage/$rawImage';
              rawImage = '$domainUrl/$rawImage';
            }

            return {
              'name': item['name'] ?? 'Fasilitas Tanpa Nama',
              'status': isOccupied ? 'Dipinjam' : 'Tersedia',
              'type': 'Fasilitas Kampus',
              'capacity': 'Kapasitas Standar',
              'isAvailable': !isOccupied,
              'image': rawImage,
            };
          });
          filteredFacilities = allFacilities;
        });
      }
    } catch (e) {
      setState(() {
        allFacilities = [];
        filteredFacilities = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _filterFacilities(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredFacilities = allFacilities;
      } else {
        filteredFacilities = allFacilities
            .where(
              (facility) => facility['name'].toString().toLowerCase().contains(
                query.toLowerCase(),
              ),
            )
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF111111)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Semua Fasilitas',
          style: TextStyle(
            color: Color(0xFF111111),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: TextField(
              controller: _searchController,
              onChanged: _filterFacilities,
              decoration: InputDecoration(
                hintText: 'Cari nama fasilitas atau gedung...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF8F9FA),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF111111)),
                  )
                : filteredFacilities.isEmpty
                ? const Center(
                    child: Text(
                      'Fasilitas tidak ditemukan',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(24),
                    itemCount: filteredFacilities.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = filteredFacilities[index];
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(color: Colors.grey[100]!),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(16),
                                image: item['image'].toString().isNotEmpty
                                    ? DecorationImage(
                                        image: NetworkImage(
                                          item['image'],
                                          headers: const {
                                            'ngrok-skip-browser-warning':
                                                '69420',
                                          },
                                        ),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: item['image'].toString().isEmpty
                                  ? const Icon(
                                      Icons.business,
                                      color: Color(0xFFFFB703),
                                      size: 32,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF111111),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: item['isAvailable']
                                              ? const Color(0xFFE8F5E9)
                                              : const Color(0xFFFFEBEE),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          item['status'],
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: item['isAvailable']
                                                ? const Color(0xFF2E7D32)
                                                : const Color(0xFFC62828),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        item['type'],
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[500],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.layers_outlined,
                                        size: 14,
                                        color: Colors.grey[400],
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item['capacity'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
