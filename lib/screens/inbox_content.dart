import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class InboxContent extends StatefulWidget {
  const InboxContent({super.key});

  @override
  State<InboxContent> createState() => _InboxContentState();
}

class _InboxContentState extends State<InboxContent> {
  List<Map<String, dynamic>> notifications = [];
  bool _isLoading = true;

  final String _baseUrl = 'GANTI API NYA';

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final response = await http.get(
        Uri.parse('$_baseUrl/notifications'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'ngrok-skip-browser-warning': '69420',
        },
      );

      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        final List dataList = resData['data'] ?? [];

        setState(() {
          notifications = dataList.map((item) {
            return {
              'id': item['id'],
              'title': item['title'] ?? 'Notifikasi',
              'message': item['message'] ?? '',
              'time': item['time_ago'] ?? 'Baru saja',
              'type': item['type'] ?? 'info', // success, warning, action, info
              'isRead': item['is_read'] == 1 || item['is_read'] == true,
            };
          }).toList();
        });
      }
    } catch (e) {
      setState(() {
        notifications = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      // Optimistic update UI agar terasa cepat
      setState(() {
        for (var notif in notifications) {
          notif['isRead'] = true;
        }
      });

      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      // Tembak API untuk update database di background
      await http.post(
        Uri.parse('$_baseUrl/notifications/read-all'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'ngrok-skip-browser-warning': '69420',
        },
      );
    } catch (e) {
      // Abaikan jika error koneksi, data akan kembali normal saat refresh
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kotak Masuk',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111111),
                  ),
                ),
                if (notifications.any((n) => n['isRead'] == false))
                  TextButton(
                    onPressed: _markAllAsRead,
                    child: const Text(
                      'Tandai baca semua',
                      style: TextStyle(
                        color: Color(0xFFFFB703),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF111111)),
                  )
                : notifications.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada pesan masuk.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 8.0,
                    ),
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      return _buildNotificationCard(item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> item) {
    Color iconColor;
    IconData iconData;
    Color bgColor;

    switch (item['type']) {
      case 'success':
        iconColor = const Color(0xFF27AE60);
        iconData = Icons.check_circle;
        bgColor = const Color(0xFFE8F8F5);
        break;
      case 'warning':
        iconColor = const Color(0xFFF39C12);
        iconData = Icons.access_time_filled;
        bgColor = const Color(0xFFFEF9E7);
        break;
      case 'action':
        iconColor = const Color(0xFF8E44AD);
        iconData = Icons.assignment_turned_in;
        bgColor = const Color(0xFFF5EEF8);
        break;
      default:
        iconColor = const Color(0xFF2980B9);
        iconData = Icons.info;
        bgColor = const Color(0xFFEBF5FB);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: item['isRead'] ? Colors.white : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: item['isRead']
              ? Colors.grey[200]!
              : const Color(0xFFFFB703).withOpacity(0.5),
          width: item['isRead'] ? 1 : 1.5,
        ),
        boxShadow: item['isRead']
            ? []
            : [
                BoxShadow(
                  color: const Color(0xFFFFB703).withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
            child: Icon(iconData, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item['title'],
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111111),
                        ),
                      ),
                    ),
                    Text(
                      item['time'],
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item['message'],
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
