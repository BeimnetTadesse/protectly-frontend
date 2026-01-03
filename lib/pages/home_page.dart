// lib/pages/home_page.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';
import 'main_screen.dart';
import 'notification_page.dart';
import 'maps_page.dart';
import 'package:Protectly/core/api.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final storage = const FlutterSecureStorage();
  List<dynamic> recentIncidents = [];
  bool hasUnread = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    Future.delayed(const Duration(seconds: 15), () async {
      if (mounted) {
        await _fetchRecentIncidents();
        _startAutoRefresh();
      }
    });
  }

  Future<void> _fetchData() async {
    await Future.wait([
      _fetchRecentIncidents(),
      _fetchUnreadStatus(),
    ]);
  }

  Future<void> _fetchRecentIncidents() async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/incidents/"),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        data.sort((a, b) {
          final aTime = DateTime.parse(a['created_at']);
          final bTime = DateTime.parse(b['created_at']);
          return bTime.compareTo(aTime);
        });

        if (mounted) {
          setState(() {
            recentIncidents = data.take(5).toList();
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching incidents: $e");
    }
  }

  Future<void> _fetchUnreadStatus() async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) return;

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/notifications/"),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        if (mounted) {
          setState(() {
            hasUnread = data.any((n) => n['is_read'] == false);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching notifications: $e");
    }
  }

  void _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationPage()),
    );
    _fetchUnreadStatus();
  }

  Color _getIncidentColor(String type) {
    type = type.toLowerCase();
    if (['crime', 'fire'].contains(type)) return const Color(0xFFEF4444);
    if (['traffic', 'accident'].contains(type)) return const Color(0xFF3B82F6);
    return const Color(0xFFF59E0B);
  }

  IconData _getIncidentIcon(String type) {
    type = type.toLowerCase();
    if (type == 'crime') return Icons.gavel_outlined;
    if (type == 'traffic') return Icons.traffic_outlined;
    return Icons.warning_amber_rounded;
  }

  String _formatRelativeTime(String dateString) {
    try {
      final date = DateTime.parse(dateString).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final reportDate = DateTime(date.year, date.month, date.day);

      String dayText;
      if (reportDate == today) {
        dayText = "Today";
      } else if (reportDate == yesterday) {
        dayText = "Yesterday";
      } else {
        final difference = today.difference(reportDate).inDays;
        if (difference < 7) {
          final days = [
            'Sunday',
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
            'Saturday'
          ];
          dayText = days[date.weekday % 7];
        } else {
          final months = [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec'
          ];
          dayText = '${months[date.month - 1]} ${date.day}';
        }
      }

      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour < 12 ? 'AM' : 'PM';
      return '$dayText, $hour:$minute $period';
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildSectionHeader(String title) {
    return Text(title,
        style: const TextStyle(
            fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)));
  }

  // -------------------- INCIDENT DETAIL MODAL --------------------
  void _showIncidentDetail(dynamic incident) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final reporter = incident['is_anonymous'] == true
            ? "Anonymous"
            : (incident['email'] ?? "Unknown");

        final time = _formatRelativeTime(incident['created_at'] ?? "");
        final media = incident['media'] as List<dynamic>? ?? [];

        LatLng? location;
        if (incident['latitude'] != null && incident['longitude'] != null) {
          location = LatLng(
            double.tryParse(incident['latitude'].toString()) ?? 0,
            double.tryParse(incident['longitude'].toString()) ?? 0,
          );
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    incident['incident_type']?.toString().toUpperCase() ?? "Report",
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: location != null
                        ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MapsPage(focusLocation: location!),
                        ),
                      );
                    }
                        : null,
                    child: Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            size: 18, color: Colors.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            incident['location_name'] != null &&
                                incident['location_name']
                                    .toString()
                                    .trim()
                                    .isNotEmpty
                                ? incident['location_name']
                                : location != null
                                ? "${location.latitude}, ${location.longitude}"
                                : "Location not available",
                            style: TextStyle(
                              fontSize: 14,
                              color:
                              location != null ? Colors.blue : Colors.grey,
                              decoration: location != null
                                  ? TextDecoration.underline
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.access_time_outlined,
                          size: 18, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(time, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 18, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(reporter, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (incident['description'] != null &&
                      incident['description'].toString().trim().isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Description",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(incident['description'],
                            style: const TextStyle(
                                fontSize: 14, color: Colors.black87)),
                        const SizedBox(height: 16),
                      ],
                    ),
                  if (media.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Media",
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 120,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: media.length,
                            separatorBuilder: (_, __) =>
                            const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final img = media[index]['image'] ?? '';
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  img,
                                  width: 150,
                                  height: 120,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (context, error, stackTrace) =>
                                      Container(
                                        width: 150,
                                        height: 120,
                                        color: Colors.grey[200],
                                        child: const Icon(Icons.broken_image,
                                            color: Colors.grey),
                                      ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // -------------------- BUILD UI --------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        toolbarHeight: 70,
        title: Row(
          children: [
            Image.asset(
              'assets/images/protectly.png',
              width: 42,
              height: 42,
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Protectly',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "Stay safe, stay connected",
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded,
                    color: Color(0xFF64748B), size: 28),
                onPressed: _openNotifications,
              ),
              if (hasUnread)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5)),
                  ),
                )
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchRecentIncidents,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusSection(),
              const SizedBox(height: 20),
              _buildSOSButton(),
              const SizedBox(height: 30),
              _buildSectionHeader("Quick Actions"),
              const SizedBox(height: 16),
              _buildQuickActions(),
              const SizedBox(height: 30),
              _buildSectionHeader("Recent Incidents"),
              const SizedBox(height: 16),
              if (recentIncidents.isEmpty)
                const Center(
                    child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text("No recent incidents.",
                            style: TextStyle(color: Colors.grey)))),
              ...recentIncidents.map(_buildIncidentCard),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusSection() {
    return Row(
      children: [
        Expanded(
            child: _buildInfoCard(
                "About App", "Protectly v1.0", Icons.info_outline, Colors.blue)),
        const SizedBox(width: 16),
        Expanded(
          child: _buildInfoCard(
            "Community Alerts",
            "Stay informed",
            Icons.notifications_active_outlined,
            Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF64748B).withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 12),
          Text(value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey[900])),
          const SizedBox(height: 4),
          Text(title,
              style: TextStyle(
                  fontSize: 12, color: Colors.blueGrey[400], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildSOSButton() {
    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 3)));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFDC2626),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFFB91C1C).withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        alignment: Alignment.center,
        child: const Text(
          "EMERGENCY SOS",
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildActionButton("Report", Icons.add_moderator_outlined, Colors.indigo,
                () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 1)))),
        _buildActionButton("Map", Icons.map_outlined, Colors.teal,
                () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 2)))),
        _buildActionButton("Share", Icons.send_rounded, Colors.orange,
                () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 3)))),
        _buildActionButton("Contacts", Icons.people_outline, Colors.pink,
                () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 5)))),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFF64748B).withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
        ],
      ),
    );
  }

  Widget _buildIncidentCard(dynamic incident) {
    final type = incident['incident_type']?.toString() ?? "Unknown";
    final Color color = _getIncidentColor(type);
    final placeName = (incident['location_name'] != null &&
        incident['location_name'].toString().trim().isNotEmpty)
        ? incident['location_name']
        : '${incident['latitude']}, ${incident['longitude']}';
    final time = _formatRelativeTime(incident['created_at'] ?? "");

    return GestureDetector(
      onTap: () => _showIncidentDetail(incident),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: type + time
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration:
                      BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: Icon(_getIncidentIcon(type), color: color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Text(type.toUpperCase(),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
                Text(time, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
            const SizedBox(height: 8),
            Text(placeName, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            const SizedBox(height: 4),
            if (incident['description'] != null && incident['description'].toString().trim().isNotEmpty)
              Text(incident['description'], style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
          ],
        ),
      ),
    );
  }
}
