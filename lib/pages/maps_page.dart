import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:Protectly/core/api.dart'; // Import the ApiConfig
import 'login_page.dart';

class MapsPage extends StatefulWidget {
  final LatLng? focusLocation;
  const MapsPage({super.key, this.focusLocation});

  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  int selectedFilter = 0; // 0 = Live Alerts, 1 = Safe Zones, 2 = High Risk
  String safeZoneType = 'hospital'; // 'hospital' or 'police'

  final LatLng initialCenter = const LatLng(9.03, 38.74);
  final MapController _mapController = MapController();
  final storage = const FlutterSecureStorage();

  List<dynamic> incidents = [];
  List<Map<String, dynamic>> safeZones = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchIncidents();
    _loadSafeZones();
  }

  // ==================== API FETCH FUNCTIONS ====================
  Future<void> _fetchIncidents() async {
    try {
      final token = await storage.read(key: 'authToken');
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/incidents/'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );

      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            incidents = json.decode(response.body);
            isLoading = false;
          });
        }
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        debugPrint("Failed to fetch incidents: ${response.statusCode}");
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching incidents: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _fetchSafeZones(String type) async {
    final city = "Addis Ababa";
    final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search.php?q=$type,$city&format=jsonv2');

    try {
      final response = await http.get(url, headers: {
        'User-Agent': 'ProtectlyApp/1.0'
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List<dynamic>;
        return data.map((place) {
          String rawName = place['display_name'] ?? '';
          // Keep only English/Latin letters, numbers, spaces, comma, dash, dot
          String englishName = rawName.replaceAll(RegExp(r'[^\x00-\x7F]'), '').trim();
          if (englishName.isEmpty) return null;

          // Take first 3 parts separated by comma for clean name
          List<String> parts = englishName.split(',').map((e) => e.trim()).toList();
          String cleanName = parts.length >= 3
              ? "${parts[0]}, ${parts[1]}, ${parts[2]}"
              : englishName;

          return {
            'name': cleanName,
            'lat': double.tryParse(place['lat'].toString()) ?? 0,
            'lng': double.tryParse(place['lon'].toString()) ?? 0,
          };
        }).where((p) => p != null).cast<Map<String, dynamic>>().toList();
      }
    } catch (e) {
      debugPrint("Error fetching $type: $e");
    }
    return [];
  }

  void _loadSafeZones() async {
    setState(() => isLoading = true);
    safeZones = await _fetchSafeZones(safeZoneType);
    setState(() => isLoading = false);
  }

  void _handleTokenExpired() async {
    await storage.delete(key: 'authToken');
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
      );
    }
  }

  // ==================== HELPER FUNCTIONS ====================
  Color _getRiskColor(String type) {
    if (['crime', 'fire', 'high risk'].contains(type.toLowerCase())) return Colors.red;
    if (['hazard', 'accident', 'suspicious', 'traffic'].contains(type.toLowerCase())) return Colors.orange;
    return Colors.blue;
  }

  void _onFilterChanged(int index) {
    setState(() {
      selectedFilter = index;
    });
  }

  void _onSafeZoneTypeChanged(String type) {
    setState(() {
      safeZoneType = type;
    });
    _loadSafeZones();
  }

  void _showIncidentDetails(dynamic incident) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final time = incident['created_at'] != null
            ? DateTime.parse(incident['created_at']).toLocal()
            : null;

        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    incident['incident_type'].toString().toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close)
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                incident['description'] ?? "No description",
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              if (incident['location_name'] != null && incident['location_name'].toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          incident['location_name'],
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                time != null
                    ? "Reported: ${time.toLocal().toString().split('.')[0]}"
                    : "Reported: Unknown",
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPlaceDetails(Map<String, dynamic> place, String type) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    type.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close)
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(place['name'], style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text(
                "Location: ${place['lat'].toStringAsFixed(6)}, ${place['lng'].toStringAsFixed(6)}",
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== BUILD ====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Safety Map",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.black),
            onPressed: () {
              setState(() => isLoading = true);
              _fetchIncidents();
              _loadSafeZones();
            },
          )
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: widget.focusLocation ?? initialCenter,
                      initialZoom: widget.focusLocation != null ? 15.0 : 13.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.simple_app',
                      ),

                      if (widget.focusLocation != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: widget.focusLocation!,
                              width: 60,
                              height: 60,
                              child: const Column(
                                children: [
                                  Icon(Icons.location_on, color: Colors.redAccent, size: 40),
                                  Text("VICTIM", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 10)),
                                ],
                              ),
                            )
                          ],
                        ),

                      if (selectedFilter == 1)
                        MarkerLayer(
                          markers: safeZones.map((place) {
                            return Marker(
                              point: LatLng(place['lat'], place['lng']),
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () {
                                  _showPlaceDetails(place, safeZoneType == 'hospital' ? 'Hospital' : 'Police Station');
                                  _mapController.move(LatLng(place['lat'], place['lng']), 15);
                                },
                                child: Icon(
                                  safeZoneType == 'hospital' ? Icons.local_hospital : Icons.local_police,
                                  color: safeZoneType == 'hospital' ? Colors.green : Colors.blue,
                                  size: 36,
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                      if (selectedFilter != 1)
                        MarkerLayer(
                          markers: incidents.map((incident) {
                            double lat = double.tryParse(incident['latitude'].toString()) ?? 0;
                            double lng = double.tryParse(incident['longitude'].toString()) ?? 0;
                            if (lat == 0 || lng == 0) return const Marker(point: LatLng(0,0), child: SizedBox());
                            return Marker(
                              point: LatLng(lat, lng),
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () => _showIncidentDetails(incident),
                                child: Icon(Icons.location_on, color: _getRiskColor(incident['incident_type'].toString()), size: 40),
                              ),
                            );
                          }).where((m) => m.point.latitude != 0).toList(),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            Expanded(
              flex: 3,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _filterButton("Live Alerts", 0, icon: Icons.bolt),
                        const SizedBox(width: 12),
                        _filterButton("Safe Zones", 1, icon: Icons.shield),
                        const SizedBox(width: 12),
                        _filterButton("High Risk", 2, icon: Icons.warning_amber),
                      ],
                    ),
                  ),
                  if (selectedFilter == 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          _safeZoneTypeButton("Hospitals", 'hospital', Colors.green),
                          const SizedBox(width: 12),
                          _safeZoneTypeButton("Police Stations", 'police', Colors.blue),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        selectedFilter == 0 ? "Recent Incidents" :
                        selectedFilter == 1 ? "Safe Zones" : "High Risk Zones",
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildListContent(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== WIDGET HELPERS ====================
  Widget _filterButton(String title, int index, {required IconData icon}) {
    bool isActive = selectedFilter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onFilterChanged(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF4A7FF7) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isActive ? const Color(0xFF4A7FF7) : Colors.grey.shade300, width: isActive ? 2 : 1),
          ),
          child: Column(
            children: [
              Icon(icon, color: isActive ? Colors.white : Colors.grey.shade700, size: 20),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _safeZoneTypeButton(String title, String type, Color color) {
    bool isActive = safeZoneType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onSafeZoneTypeChanged(type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? color : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isActive ? color : Colors.grey.shade300, width: 1.5),
          ),
          child: Center(
            child: Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }

  Widget _buildListContent() {
    if (selectedFilter == 1) {
      if (safeZones.isEmpty) {
        return const Center(child: Text("No safe zones found"));
      }
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: safeZones.map((place) => GestureDetector(
          onTap: () {
            _mapController.move(LatLng(place['lat'], place['lng']), 15);
          },
          child: _safeZoneCard(place['name'], safeZoneType == 'hospital' ? "Hospital" : "Police Station",
              safeZoneType == 'hospital' ? Colors.green : Colors.blue),
        )).toList(),
      );
    }

    List<dynamic> displayList = incidents;
    if (selectedFilter == 2) {
      displayList = incidents.where((i) {
        String type = i['incident_type'].toString().toLowerCase();
        return type == 'crime' || type == 'fire' || type == 'high risk';
      }).toList();
    }

    if (displayList.isEmpty) {
      return const Center(child: Text("No incidents found"));
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: displayList.length,
      itemBuilder: (context, index) {
        final item = displayList[index];
        return _incidentCard(item);
      },
    );
  }

  Widget _safeZoneCard(String title, String subtitle, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            subtitle == "Hospital" ? Icons.local_hospital : Icons.local_police,
            color: color,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _incidentCard(dynamic incident) {
    Color color = _getRiskColor(incident['incident_type'].toString());
    final time = incident['created_at'] != null
        ? DateTime.parse(incident['created_at']).toLocal()
        : null;

    return GestureDetector(
      onTap: () {
        try {
          double lat = double.parse(incident['latitude'].toString());
          double lng = double.parse(incident['longitude'].toString());
          _mapController.move(LatLng(lat, lng), 15);
        } catch (_) {}
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.1),
              child: Icon(Icons.location_on, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    incident['incident_type'].toString().toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    incident['description'] ?? "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 4),
                  if (time != null)
                    Text(
                      "Reported: ${time.hour}:${time.minute.toString().padLeft(2, '0')}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}