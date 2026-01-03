import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';
import 'package:Protectly/core/api.dart';
import 'maps_page.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  final storage = const FlutterSecureStorage();
  List<dynamic> notifications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  // ================= FETCH =================
  Future<void> _fetchNotifications() async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) return;

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/notifications/"),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        setState(() {
          notifications = data;
          isLoading = false;
        });

        // mark unread as read
        for (var n in data) {
          if (n['is_read'] == false) {
            _markAsRead(n['id'], token);
          }
        }
      } else {
        setState(() => isLoading = false);
      }
    } catch (_) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _markAsRead(int id, String token) async {
    try {
      await http.patch(
        Uri.parse("${ApiConfig.baseUrl}/api/notifications/$id/mark_read/"),
        headers: {'Authorization': 'Bearer $token'},
      );
    } catch (_) {}
  }

  // ================= DELETE =================
  Future<void> _deleteNotification(int id) async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) return;

      final res = await http.delete(
        Uri.parse("${ApiConfig.baseUrl}/api/notifications/$id/"),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 204) {
        setState(() {
          notifications.removeWhere((n) => n['id'] == id);
        });
      }
    } catch (_) {}
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text(
          "Notifications",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
          ? const Center(
        child: Text("No notifications yet",
            style: TextStyle(color: Colors.grey)),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: notifications.length,
        itemBuilder: (context, index) {
          return _notificationCard(notifications[index]);
        },
      ),
    );
  }

  // ================= CARD =================
  Widget _notificationCard(dynamic n) {
    final title = n['title'] ?? 'Notification';
    final message = n['message'] ?? '';
    final createdAt = n['created_at'] != null
        ? n['created_at'].toString().split('T')[0]
        : 'Just now';

    final alert = n['emergency_alert'];

    LatLng? focusLocation;
    if (alert != null &&
        alert['latitude'] != null &&
        alert['longitude'] != null) {
      focusLocation = LatLng(
        double.parse(alert['latitude'].toString()),
        double.parse(alert['longitude'].toString()),
      );
    }

    return GestureDetector(
      onTap: focusLocation != null
          ? () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MapsPage(focusLocation: focusLocation),
          ),
        );
      }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child:
                    const Icon(Icons.warning, color: Colors.red),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        size: 18, color: Colors.grey),
                    onPressed: () => _deleteNotification(n['id']),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(message,
                  style: const TextStyle(color: Colors.black87)),
              if (alert != null) ...[
                const SizedBox(height: 6),
                Text(
                  "📍 ${alert['location_name'] ?? 'Tap to view location'}",
                  style: const TextStyle(
                      fontSize: 13, color: Colors.blue),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                createdAt,
                style:
                const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
