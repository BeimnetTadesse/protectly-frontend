import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import 'main_screen.dart';
import 'profile_page.dart';
import 'package:Protectly/core/api.dart'; // Import the ApiConfig

class SOSPage extends StatefulWidget {
  const SOSPage({super.key});

  @override
  State<SOSPage> createState() => _SOSPageState();
}

class _SOSPageState extends State<SOSPage> {
  final Color primary = const Color(0xFF4A7FF7);
  final storage = const FlutterSecureStorage();

  bool locationShared = false;
  bool isSendingAlert = false;
  List<dynamic> contacts = [];

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  // ================= API =================

  Future<void> _fetchContacts() async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/emergency-contacts/'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        setState(() {
          contacts = json.decode(response.body);
        });
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      }
    } catch (_) {
      debugPrint("Error fetching contacts");
    }
  }

  Future<void> _callPolice() async {
    final Uri uri = Uri(scheme: 'tel', path: '991');

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      _showSnackbar("Please dial 991 manually", Colors.red);
    }
  }

  Future<void> _sendEmergencyAlert() async {
    setState(() => isSendingAlert = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnackbar("Location permission denied", Colors.red);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showSnackbar("Location permission permanently denied. Enable in settings.", Colors.red);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Round to 6 decimal places
      final latitude = double.parse(position.latitude.toStringAsFixed(6));
      final longitude = double.parse(position.longitude.toStringAsFixed(6));

      // Reverse geocode to get place name
      String locationName = "$latitude, $longitude";
      try {
        List<Placemark> placemarks =
        await placemarkFromCoordinates(latitude, longitude);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          locationName =
              "${place.name ?? ''}, ${place.locality ?? ''}, ${place.administrativeArea ?? ''}, ${place.country ?? ''}"
                  .replaceAll(RegExp(r'^, |, $'), '');
        }
      } catch (_) {
        debugPrint("Reverse geocoding failed");
      }

      final token = await storage.read(key: 'authToken');
      if (token == null) return;

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/emergency-alerts/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          "latitude": latitude,
          "longitude": longitude,
          "message": "I need help immediately!",
          "location_name": locationName,
          "is_active": true
        }),
      );

      if (response.statusCode == 201) {
        setState(() => locationShared = true);
        _showSnackbar("SOS alert sent successfully", Colors.green);
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        _showSnackbar("Failed to send alert (${response.statusCode})", Colors.red);
      }
    } catch (e) {
      debugPrint("Error sending SOS: $e");
      _showSnackbar("Error sending SOS", Colors.red);
    } finally {
      if (mounted) setState(() => isSendingAlert = false);
    }
  }

  void _handleTokenExpired() async {
    await storage.delete(key: 'authToken');
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 0)),
            (route) => false,
      );
    }
  }

  void _showSnackbar(String msg, Color bg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: bg),
    );
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const MainScreen(initialTab: 0),
              ),
                  (_) => false,
            );
          },
        ),
        title: const Text(
          "Emergency SOS",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildSOSCircle(),
            const SizedBox(height: 28),
            _buildQuickActions(),
            const SizedBox(height: 30),
            _buildContactsHeader(),
            const SizedBox(height: 12),
            if (contacts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  "No emergency contacts added.",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ...contacts.map(_buildContactCard),
          ],
        ),
      ),
    );
  }

  Widget _buildSOSCircle() {
    return GestureDetector(
      onTap: isSendingAlert ? null : _sendEmergencyAlert,
      child: Container(
        width: 220,
        height: 220,
        decoration: BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 6,
            )
          ],
        ),
        child: Center(
          child: isSendingAlert
              ? const CircularProgressIndicator(color: Colors.white)
              : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "SOS",
                style: TextStyle(
                  fontSize: 40,
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                locationShared ? "Location Sent ✓" : "Tap for Emergency",
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _actionTile(
            icon: Icons.call,
            title: "Call Police (991)",
            onTap: _callPolice,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _actionTile(
            icon: Icons.share_location,
            title: "Share Location",
            onTap: _sendEmergencyAlert,
            isActive: !isSendingAlert,
          ),
        ),
      ],
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isActive = true,
  }) {
    return InkWell(
      onTap: isActive ? onTap : null,
      child: Container(
        height: 90,
        decoration: BoxDecoration(
          color: isActive ? primary : primary.withOpacity(0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Emergency Contacts",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        TextButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfilePage(initialTab: 1),
              ),
            ).then((_) {
              // Refresh contacts when returning from profile page
              _fetchContacts();
            });
          },
          child: const Text(
            "Manage",
            style: TextStyle(
              color: Color(0xFF4A7FF7),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard(dynamic contact) {
    final relation = contact['relation'] ?? 'Contact';
    final user = contact['contact'];

    String name = "User";
    String phone = "";

    if (user is Map) {
      name = "${user['first_name']} ${user['last_name']}".trim();
      if (name.isEmpty) name = user['email'] ?? "User";
      phone = user['phone_number'] ?? "";
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEFF6FF),
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: Color(0xFF4A7FF7),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  relation,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
              ],
            ),
          ),

        ],
      ),
    );
  }
}