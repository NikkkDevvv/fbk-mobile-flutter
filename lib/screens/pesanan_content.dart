import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PesananContent extends StatefulWidget {
  const PesananContent({super.key});

  @override
  State<PesananContent> createState() => _PesananContentState();
}

class _PesananContentState extends State<PesananContent> {
  int _currentBookingIndex = 0;
  late PageController _pageController;
  bool _isLoading = true;

  final String _baseUrl = 'GANTI API NYA';

  List<Map<String, dynamic>> activeBookings = [];
  List<Map<String, dynamic>> availableFacilities = [];

  final TextEditingController _tanggalController = TextEditingController();
  final TextEditingController _mulaiController = TextEditingController();
  final TextEditingController _selesaiController = TextEditingController();
  final TextEditingController _lembagaController = TextEditingController();
  final TextEditingController _keteranganController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.85);
    _fetchPesananData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _tanggalController.dispose();
    _mulaiController.dispose();
    _selesaiController.dispose();
    _lembagaController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF111111),
              onPrimary: Colors.white,
              onSurface: Color(0xFF111111),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _tanggalController.text = picked.toString().split(' ')[0];
      });
    }
  }

  Future<void> _selectTime(
    BuildContext context,
    TextEditingController controller,
  ) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF111111),
              onPrimary: Colors.white,
              onSurface: Color(0xFF111111),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final hour = picked.hour.toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');
      setState(() {
        controller.text = '$hour:$minute';
      });
    }
  }

  Future<void> _fetchPesananData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final headers = {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'ngrok-skip-browser-warning': '69420',
      };

      final bookRes = await http.get(
        Uri.parse('$_baseUrl/booking/history'),
        headers: headers,
      );
      if (bookRes.statusCode == 200) {
        final bookData = jsonDecode(bookRes.body);
        final List bookList = bookData['data'] ?? bookData;

        setState(() {
          activeBookings = bookList.map((item) {
            String statusRaw = (item['status'] ?? 'Pending')
                .toString()
                .toLowerCase();
            Color statusColor = const Color(0xFFF39C12);
            String statusText = 'Pending';

            if (statusRaw == 'disetujui') {
              statusColor = const Color(0xFF27AE60);
              statusText = 'Disetujui';
            } else if (statusRaw == 'ditolak') {
              statusColor = const Color(0xFFC62828);
              statusText = 'Ditolak';
            }

            return {
              'facility': item['facility'] != null
                  ? (item['facility']['name'] ?? 'Fasilitas')
                  : (item['nama_fasilitas'] ?? 'Fasilitas'),
              'date': item['booking_date'] ?? '',
              'status': statusText,
              'color': statusColor,
            };
          }).toList();
        });
      }

      final fasRes = await http.get(
        Uri.parse('$_baseUrl/fasilitas'),
        headers: headers,
      );
      if (fasRes.statusCode == 200) {
        final fasData = jsonDecode(fasRes.body);
        final List fasList = fasData['data'] ?? fasData;
        final String domainUrl = _baseUrl.replaceAll('/api', '');

        setState(() {
          availableFacilities = fasList.map((item) {
            String rawImage = item['image'] ?? '';
            if (rawImage.isNotEmpty && !rawImage.startsWith('http')) {
              if (rawImage.startsWith('/')) rawImage = rawImage.substring(1);
              if (!rawImage.startsWith('storage/'))
                rawImage = 'storage/$rawImage';
              rawImage = '$domainUrl/$rawImage';
            }

            final List activeBookingsList = item['bookings'] ?? [];
            final bool isOccupied = activeBookingsList.isNotEmpty;

            return {
              'id': item['id'],
              'name': item['name'] ?? 'Gedung',
              'image': rawImage,
              'status': isOccupied ? 'Dipinjam' : 'Tersedia',
              'desc': isOccupied
                  ? 'Fasilitas sedang digunakan kegiatan lain.'
                  : 'Fasilitas saat ini bebas dan dapat digunakan.',
              'isAvailable': !isOccupied,
            };
          }).toList();
        });
      }
    } catch (e) {
      setState(() {
        activeBookings = [];
        availableFacilities = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitBooking(int facilityId) async {
    if (_tanggalController.text.isEmpty ||
        _mulaiController.text.isEmpty ||
        _selesaiController.text.isEmpty ||
        _lembagaController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua bidang formulir wajib diisi!'),
          backgroundColor: Color(0xFFC62828),
        ),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.post(
        Uri.parse('$_baseUrl/booking'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'ngrok-skip-browser-warning': '69420',
        },
        body: {
          'facility_id': facilityId.toString(),
          'booking_date': _tanggalController.text,
          'jam_mulai': _mulaiController.text,
          'jam_selesai': _selesaiController.text,
          'nama_lembaga': _lembagaController.text,
          'keterangan': _keteranganController.text,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengajuan peminjaman berhasil dikirim!'),
            backgroundColor: Color(0xFF27AE60),
          ),
        );
        _tanggalController.clear();
        _mulaiController.clear();
        _selesaiController.clear();
        _lembagaController.clear();
        _keteranganController.clear();

        setState(() {
          _isLoading = true;
        });
        _fetchPesananData();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengirim pengajuan. Periksa jadwal.'),
            backgroundColor: Color(0xFFC62828),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terjadi gangguan koneksi jaringan.'),
          backgroundColor: Color(0xFFC62828),
        ),
      );
    }
  }

  void _showBookingModal(
    BuildContext context,
    int facilityId,
    String facilityName,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 24),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text(
                  'Pinjam $facilityName',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111111),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    left: 24.0,
                    right: 24.0,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTextField(
                        'Tanggal Peminjaman',
                        Icons.calendar_today,
                        _tanggalController,
                        readOnly: true,
                        onTap: () => _selectDate(context),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              'Jam Mulai',
                              Icons.access_time,
                              _mulaiController,
                              readOnly: true,
                              onTap: () =>
                                  _selectTime(context, _mulaiController),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              'Jam Selesai',
                              Icons.access_time,
                              _selesaiController,
                              readOnly: true,
                              onTap: () =>
                                  _selectTime(context, _selesaiController),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        'Nama Lembaga / Organisasi',
                        Icons.groups,
                        _lembagaController,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        'Keterangan Kegiatan',
                        Icons.description,
                        _keteranganController,
                        maxLines: 3,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () => _submitBooking(facilityId),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF111111),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Ajukan Peminjaman',
                            style: TextStyle(
                              color: Color(0xFFFFB703),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextField(
    String label,
    IconData icon,
    TextEditingController controller, {
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          decoration: InputDecoration(
            prefixIcon: maxLines == 1
                ? Icon(icon, color: Colors.grey[400])
                : null,
            filled: true,
            fillColor: const Color(0xFFF8F9FA),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF111111)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Text(
                    'Pesanan Fasilitas',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111111),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    'Sedang Diajukan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111111),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                activeBookings.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.0,
                          vertical: 16,
                        ),
                        child: Text(
                          'Belum ada riwayat pengajuan peminjaman.',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          SizedBox(
                            height: 110,
                            child: PageView.builder(
                              controller: _pageController,
                              onPageChanged: (index) {
                                setState(() {
                                  _currentBookingIndex = index;
                                });
                              },
                              itemCount: activeBookings.length,
                              itemBuilder: (context, index) {
                                final item = activeBookings[index];
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                  ),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8F9FA),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: item['color'].withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          item['status'],
                                          style: TextStyle(
                                            color: item['color'],
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        item['facility'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: Color(0xFF111111),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item['date'],
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500],
                                        ),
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
                              activeBookings.length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: _currentBookingIndex == index ? 24 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _currentBookingIndex == index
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
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text(
                    'Fasilitas Tersedia',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111111),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: availableFacilities.isEmpty
                      ? const Center(
                          child: Text(
                            'Tidak ada fasilitas tersedia.',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            bottom: 24,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 0.58,
                              ),
                          itemCount: availableFacilities.length,
                          itemBuilder: (context, index) {
                            final item = availableFacilities[index];
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                                border: Border.all(color: Colors.grey[100]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(16),
                                    ),
                                    child: item['image'].toString().isNotEmpty
                                        ? Image.network(
                                            item['image'],
                                            height: 100,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            headers: const {
                                              'ngrok-skip-browser-warning':
                                                  '69420',
                                            },
                                            errorBuilder:
                                                (
                                                  context,
                                                  error,
                                                  stackTrace,
                                                ) => Container(
                                                  height: 100,
                                                  color: Colors.grey[200],
                                                  child: const Icon(
                                                    Icons.image_not_supported,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                          )
                                        : Container(
                                            height: 100,
                                            color: Colors.grey[200],
                                            child: const Icon(
                                              Icons.image,
                                              color: Colors.grey,
                                            ),
                                          ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['name'],
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF111111),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: item['isAvailable']
                                                  ? const Color(0xFFE8F5E9)
                                                  : const Color(0xFFFFEBEE),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Icon(
                                                      item['isAvailable']
                                                          ? Icons.check_circle
                                                          : Icons.error,
                                                      color: item['isAvailable']
                                                          ? const Color(
                                                              0xFF2E7D32,
                                                            )
                                                          : const Color(
                                                              0xFFC62828,
                                                            ),
                                                      size: 14,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      item['status'],
                                                      style: TextStyle(
                                                        color:
                                                            item['isAvailable']
                                                            ? const Color(
                                                                0xFF2E7D32,
                                                              )
                                                            : const Color(
                                                                0xFFC62828,
                                                              ),
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  item['desc'],
                                                  style: TextStyle(
                                                    color: item['isAvailable']
                                                        ? const Color(
                                                            0xFF2E7D32,
                                                          ).withOpacity(0.8)
                                                        : const Color(
                                                            0xFFC62828,
                                                          ).withOpacity(0.8),
                                                    fontSize: 10,
                                                  ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Spacer(),
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton(
                                              onPressed: item['isAvailable']
                                                  ? () => _showBookingModal(
                                                      context,
                                                      item['id'],
                                                      item['name'],
                                                    )
                                                  : null,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFFFFB703,
                                                ),
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 8,
                                                    ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              child: const Text(
                                                'Pinjam',
                                                style: TextStyle(
                                                  color: Color(0xFF111111),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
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
