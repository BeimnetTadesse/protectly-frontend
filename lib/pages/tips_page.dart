// lib/pages/tips_page.dart
import 'package:flutter/material.dart';
import 'main_screen.dart';

class TipsPage extends StatefulWidget {
  const TipsPage({super.key});

  @override
  State<TipsPage> createState() => _TipsPageState();
}

class _TipsPageState extends State<TipsPage> {
  String selectedCategory = "All";

  final List<String> categories = [
    "All",
    "Travel",
    "Home Safety",
    "Personal",
    "Night Safety",
  ];

  final List<Map<String, String>> tips = [
    {
      "title": "Stay alert in crowded places",
      "category": "Personal",
      "description": "Keep valuables hidden, maintain awareness of surroundings and trust your instincts.",
    },
    {
      "title": "Safe route planning",
      "category": "Travel",
      "description": "Always plan your route beforehand. Share your location with trusted contacts.",
    },
    {
      "title": "Don't open door for strangers",
      "category": "Home Safety",
      "description": "Verify identity through peephole or camera before opening.",
    },
    {
      "title": "Save emergency numbers",
      "category": "Travel",
      "description": "Save 911, 991 (police), 992 (ambulance), 993 (fire) in your phone.",
    },
    {
      "title": "Hide spare key wisely",
      "category": "Home Safety",
      "description": "Never under doormat or flower pot. Give to trusted neighbor instead.",
    },
    {
      "title": "Home security basics",
      "category": "Home Safety",
      "description": "Lock doors and windows. Use lights and security cameras when possible.",
    },
    {
      "title": "Emergency contacts setup",
      "category": "Personal",
      "description": "Maintain an updated list of emergency contacts and ensure they know your location.",
    },
    {
      "title": "Avoid walking alone at night",
      "category": "Night Safety",
      "description": "If you must, stick to well-lit main roads and busy areas.",
    },
    {
      "title": "Know safe places nearby",
      "category": "Night Safety",
      "description": "Memorize 24hr cafes, hotels, or police stations along your route.",
    },
  ];

  @override
  Widget build(BuildContext context) {
    List<Map<String, String>> filteredTips = selectedCategory == "All"
        ? tips
        : tips.where((t) => t["category"] == selectedCategory).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            // THIS IS THE MAGIC: Always go back to Home tab with bottom bar
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => const MainScreen(initialTab: 0), // 0 = Home
              ),
                  (route) => false,
            );
          },
        ),
        title: const Text(
          "Safety Tips",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // CATEGORY FILTER
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: categories.map((cat) {
                    bool isSelected = cat == selectedCategory;
                    return GestureDetector(
                      onTap: () => setState(() => selectedCategory = cat),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF4A7FF7) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF4A7FF7) : Colors.grey.shade300,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),

              // LIST OF TIPS
              Expanded(
                child: ListView.builder(
                  itemCount: filteredTips.length,
                  itemBuilder: (context, index) {
                    final tip = filteredTips[index];
                    return _buildTipCard(
                      tip["title"]!,
                      tip["category"]!,
                      tip["description"]!,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard(String title, String category, String description) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            category,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 14),
          Text(
            description,
            style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.4),
          ),
        ],
      ),
    );
  }
}