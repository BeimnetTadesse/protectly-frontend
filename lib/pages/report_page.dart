import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:Protectly/core/api.dart'; // Import the ApiConfig
import 'main_screen.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  String selectedType = "crime";
  bool reportAnonymously = false;
  bool isSubmitting = false;
  bool isLoadingReports = false;
  List<Map<String, dynamic>> myReports = [];
  double? latitude;
  double? longitude;
  XFile? selectedMedia;

  final Map<String, String> reportTypesMap = {
    "Crime": "crime",
    "Suspicious Activity": "suspicious",
    "Hazard": "hazard",
    "Accident": "accident",
    "Fire": "fire",
    "Other": "other"
  };

  final List<String> reportTypesDisplay = [
    "Crime",
    "Suspicious Activity",
    "Hazard",
    "Accident",
    "Fire",
    "Other"
  ];

  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _loadMyReports();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // ===================== LOAD MY REPORTS =====================
  Future<void> _loadMyReports() async {
    if (!mounted) return;

    setState(() {
      isLoadingReports = true;
    });

    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        if (mounted) {
          setState(() {
            myReports = [];
            isLoadingReports = false;
          });
        }
        return;
      }

      String? myEmail;
      try {
        final meUrl = Uri.parse('${ApiConfig.baseUrl}/auth/users/me/');
        final meResponse = await http.get(
          meUrl,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );

        if (meResponse.statusCode == 200) {
          final meData = json.decode(meResponse.body);
          myEmail = meData['email'];
        } else if (meResponse.statusCode == 401) {
          _handleTokenExpired();
        }
      } catch (e) {
        debugPrint("Error fetching profile: $e");
      }

      if (myEmail == null) {
        if (mounted) {
          setState(() {
            myReports = [];
            isLoadingReports = false;
          });
        }
        return;
      }

      final incidentsUrl = Uri.parse('${ApiConfig.baseUrl}/api/incidents/');
      final response = await http.get(
        incidentsUrl,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> allReports = json.decode(response.body);

        final filteredReports = allReports.where((report) {
          final reportEmail = report['email'];
          return reportEmail == myEmail;
        }).toList();

        filteredReports.sort((a, b) {
          final dateA = DateTime.parse(a['created_at']);
          final dateB = DateTime.parse(b['created_at']);
          return dateB.compareTo(dateA);
        });

        if (mounted) {
          setState(() {
            myReports = List<Map<String, dynamic>>.from(filteredReports);
            isLoadingReports = false;
          });
        }
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        if (mounted) {
          setState(() {
            myReports = [];
            isLoadingReports = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          myReports = [];
          isLoadingReports = false;
        });
      }
    }
  }

  // ===================== HELPER METHODS =====================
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
          final days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
          dayText = days[date.weekday % 7];
        } else {
          final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
          dayText = '${months[date.month - 1]} ${date.day}';
        }
      }

      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour < 12 ? 'AM' : 'PM';
      return '$dayText at $hour:$minute $period';
    } catch (e) {
      return dateString;
    }
  }

  String _getIncidentTypeDisplay(String type) {
    return reportTypesMap.entries
        .firstWhere((entry) => entry.value == type, orElse: () => MapEntry("Other", "other"))
        .key;
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, duration: const Duration(seconds: 3)),
    );
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green, duration: const Duration(seconds: 3)),
    );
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

  // ===================== DELETE REPORT =====================
  Future<void> _deleteReport(int reportId, int index) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/api/incidents/$reportId/');
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        _showError("Please login to delete reports");
        return;
      }

      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 204) {
        if (mounted) {
          setState(() {
            myReports.removeAt(index);
          });
        }
        _showSuccess("Report deleted successfully");
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        _showError("Failed to delete report (${response.statusCode})");
      }
    } catch (e) {
      _showError("Error deleting report");
    }
  }

  // ===================== LOCATION =====================
  Future<void> _useCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        _showError("Location permission denied");
        return;
      }

      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      setState(() {
        latitude = position.latitude;
        longitude = position.longitude;
      });

      try {
        List<Placemark> placemarks = await placemarkFromCoordinates(latitude!, longitude!);
        if (placemarks.isNotEmpty) {
          Placemark place = placemarks.first;
          String address = '${place.street ?? ''}, ${place.locality ?? ''}'.replaceAll(', ,', ',').trim();
          if (address.endsWith(',')) address = address.substring(0, address.length - 1);
          _locationController.text = address.isNotEmpty
              ? address
              : "${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}";
        }
      } catch (_) {
        _locationController.text = "${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}";
      }
    } catch (e) {
      _showError("Failed to get current location");
    }
  }

  Future<bool> _convertPlaceToLatLng(String place) async {
    try {
      if (place.trim().isEmpty) return false;
      final locations = await locationFromAddress(place);
      if (locations.isEmpty) return false;
      setState(() {
        latitude = locations.first.latitude;
        longitude = locations.first.longitude;
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // ===================== PICK MEDIA FROM GALLERY =====================
  Future<void> _pickMedia() async {
    final ImagePicker picker = ImagePicker();
    final XFile? media = await picker.pickImage(source: ImageSource.gallery);
    if (media != null && mounted) {
      setState(() {
        selectedMedia = media;
      });
      _showSuccess("Selected media: ${media.name}");
    }
  }

  // ===================== UPLOAD MEDIA (STEP 2) =====================
  Future<void> _uploadMedia(int reportId) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/api/incident-media/');
      final token = await storage.read(key: 'authToken');

      var request = http.MultipartRequest('POST', url);
      if (token != null) request.headers['Authorization'] = 'Bearer $token';

      // 1. Foreign Key
      request.fields['incident'] = reportId.toString();

      // 2. The File (field name must be "image" as per Django model)
      if (selectedMedia != null) {
        request.files.add(await http.MultipartFile.fromPath('image', selectedMedia!.path));
      }

      var response = await request.send();

      if (response.statusCode == 201) {
        debugPrint("Image uploaded successfully for Incident $reportId");
      } else {
        final respStr = await response.stream.bytesToString();
        debugPrint("Failed to upload image: ${response.statusCode} - $respStr");
        if (mounted) _showError("Report sent, but image upload failed.");
      }
    } catch (e) {
      debugPrint("Error uploading media: $e");
      if (mounted) _showError("Report sent, but image upload failed (Network).");
    }
  }

  // ===================== SUBMIT REPORT (2-STEPS) =====================
  Future<void> _submitReport() async {
    if (!mounted) return;
    if (_descriptionController.text.trim().isEmpty) {
      _showError("Description is required");
      return;
    }
    if (_locationController.text.trim().isEmpty) {
      _showError("Please enter or select a location");
      return;
    }

    setState(() => isSubmitting = true);

    try {
      // --- VALIDATE LOCATION ---
      if (latitude == null || longitude == null) {
        final success = await _convertPlaceToLatLng(_locationController.text.trim());
        if (!success) {
          _showError("Could not find this location. Try 'Use current location'.");
          return;
        }
      }

      // --- PREPARE DATA ---
      final incidentTypeValue = reportTypesMap.entries
          .firstWhere((entry) => entry.value == selectedType, orElse: () => MapEntry("Other", "other"))
          .value;

      final reportData = {
        "incident_type": incidentTypeValue,
        "description": _descriptionController.text.trim(),
        "latitude": double.parse(latitude!.toStringAsFixed(6)),
        "longitude": double.parse(longitude!.toStringAsFixed(6)),
        "location_name": _locationController.text.trim(),
        "is_anonymous": reportAnonymously,
      };

      // --- STEP 1: CREATE REPORT ---
      final url = Uri.parse('${ApiConfig.baseUrl}/api/incidents/');
      final token = await storage.read(key: 'authToken');

      final headers = {'Content-Type': 'application/json'};
      if (token != null) headers['Authorization'] = 'Bearer $token';

      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(reportData),
      );

      if (response.statusCode == 201) {
        final newReport = json.decode(response.body);
        final int reportId = newReport['id'];

        // --- STEP 2: UPLOAD MEDIA (If exists) ---
        if (selectedMedia != null) {
          await _uploadMedia(reportId);
        }

        // --- FINISH ---
        _clearForm();
        if (mounted) {
          setState(() {
            myReports.insert(0, newReport);
          });
        }
        _showSuccess("Report submitted successfully!");

      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        _showError("Failed to submit report (${response.statusCode})");
        debugPrint("Error body: ${response.body}");
      }
    } catch (e) {
      debugPrint("Submit error: $e");
      _showError("Network error. Check if Django server is running.");
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  void _clearForm() {
    if (!mounted) return;
    setState(() {
      _descriptionController.clear();
      _locationController.clear();
      latitude = null;
      longitude = null;
      selectedType = "crime";
      reportAnonymously = false;
      selectedMedia = null;
    });
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainScreen(initialTab: 0)),
                  (route) => false,
            );
          },
        ),
        title: const Text(
          'Report an Incident',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text("Report Type", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: reportTypesDisplay.map((displayType) {
                  final typeValue = reportTypesMap[displayType] ?? "other";
                  final isSelected = selectedType == typeValue;
                  return GestureDetector(
                    onTap: () => setState(() => selectedType = typeValue),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF4A7FF7) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? const Color(0xFF4A7FF7) : Colors.grey.shade300),
                      ),
                      child: Text(displayType, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.black87)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              const Text("Location", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: TextField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    hintText: "Enter address or place name",
                    hintStyle: TextStyle(color: Colors.grey),
                    prefixIcon: Icon(Icons.location_on_outlined, color: Color(0xFF4A7FF7)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _useCurrentLocation,
                icon: const Icon(Icons.my_location, color: Color(0xFF4A7FF7)),
                label: const Text("Use current location", style: TextStyle(color: Color(0xFF4A7FF7))),
              ),
              if (latitude != null && longitude != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    "Coordinates: ${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}",
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              const SizedBox(height: 32),
              const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: TextField(
                  controller: _descriptionController,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: "Describe what happened in detail...",
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text("Add Media (Optional)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickMedia,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.camera_alt_outlined, size: 36, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(
                        selectedMedia != null ? selectedMedia!.name : "Tap to add photos",
                        style: const TextStyle(color: Colors.grey, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Report Anonymously", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                    Switch(
                      value: reportAnonymously,
                      onChanged: (value) => setState(() => reportAnonymously = value),
                      activeColor: const Color(0xFF4A7FF7),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submitReport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4A7FF7),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                      : const Text("Submit Report", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 40),

              // ===================== RECENT REPORTS =====================
              const Text("My Recent Reports", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (isLoadingReports)
                const Center(child: CircularProgressIndicator())
              else if (myReports.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text("No reports yet", style: TextStyle(color: Colors.grey))),
                )
              else
                Column(
                  children: myReports.asMap().entries.map((entry) {
                    final index = entry.key;
                    final report = entry.value;
                    final placeName = (report['location_name']?.trim().isNotEmpty == true)
                        ? report['location_name']
                        : '${report['latitude']}, ${report['longitude']}';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4A7FF7),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _getIncidentTypeDisplay(report['incident_type']),
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    _formatRelativeTime(report['created_at']),
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: () => _deleteReport(report['id'], index),
                                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            report['description'],
                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(placeName,
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]), overflow: TextOverflow.ellipsis),
                              ),
                              const SizedBox(width: 12),
                              Icon(report['is_anonymous'] ? Icons.visibility_off : Icons.visibility,
                                  size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(report['is_anonymous'] ? "Anonymous" : "With name",
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}