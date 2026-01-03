// lib/pages/main_screen.dart
import 'package:flutter/material.dart';

import 'home_page.dart';
import 'report_page.dart';
import 'maps_page.dart';
import 'sos_page.dart';
import 'tips_page.dart';
import 'profile_page.dart';

import 'package:latlong2/latlong.dart';

class MainScreen extends StatefulWidget {
  // Now accepts which tab to open
  final int initialTab; // 0 = Home, 1 = Report, 2 = Maps, etc.
  final dynamic args; // Extra arguments (e.g., LatLng for Maps)
  
  const MainScreen({super.key, this.initialTab = 0, this.args});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int currentIndex;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialTab; // Start on the tab you want
  }

  // Dynamic pages builder
  List<Widget> get pages {
    return [
      const HomePage(),
      const ReportPage(),
      MapsPage(focusLocation: (widget.initialTab == 2 && widget.args is LatLng) ? widget.args : null),
      const SOSPage(),
      const TipsPage(),
      const ProfilePage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF4A7FF7),
        unselectedItemColor: const Color(0xFF718096),
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_filled),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined),
            label: 'Report',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            label: 'Maps',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emergency),
            label: 'SOS',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lightbulb_outline),
            label: 'Tips',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}