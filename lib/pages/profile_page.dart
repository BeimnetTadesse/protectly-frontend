import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'login_page.dart';
import 'main_screen.dart'; // Import MainScreen for back navigation
import 'package:Protectly/core/api.dart';

class ProfilePage extends StatefulWidget {
  final int initialTab;

  const ProfilePage({
    super.key,
    this.initialTab = 0, // 0=Profile, 1=Contacts, 2=Settings
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final Color primary = const Color(0xFF4A7FF7);
  final storage = const FlutterSecureStorage();

  int selectedTab = 0; // 0 = Profile, 1 = Contacts, 2 = Settings
  bool isEditingProfile = false;
  bool isLoading = false;

  // Profile Data
  final TextEditingController firstName = TextEditingController();
  final TextEditingController lastName = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController phone = TextEditingController();
  final TextEditingController location = TextEditingController(text: "Addis Ababa, Ethiopia");

  // Contacts Data
  List<dynamic> contacts = [];

  // Settings
  bool liveLocation = true;

  // Form validation
  final GlobalKey<FormState> _profileFormKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    selectedTab = widget.initialTab;
    _fetchProfile();
    _fetchContacts();
  }

  // ==================== API ACTIONS ====================

  Future<void> _fetchProfile() async {
    setState(() => isLoading = true);
    try {
      final token = await storage.read(key: 'authToken');

      // Debug: Check if token exists
      debugPrint("Profile fetch - Token exists: ${token != null}");

      if (token == null) {
        // If no token but we're in profile page, something is wrong
        // Redirect to login
        _handleTokenExpired();
        return;
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/users/me/'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          firstName.text = data['first_name'] ?? "";
          lastName.text = data['last_name'] ?? "";
          email.text = data['email'] ?? "";
          phone.text = data['phone_number'] ?? "";
        });
      } else if (response.statusCode == 401) {
        // Token expired or invalid
        _handleTokenExpired();
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
      _showErrorSnackbar("Network error. Check connection.");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    // Validate phone number only if it's not empty
    if (phone.text.isNotEmpty && !_validatePhoneNumber(phone.text)) {
      _showErrorSnackbar("Please enter a valid phone number (only numbers, +, -, (, ))");
      return;
    }

    if (!_profileFormKey.currentState!.validate()) {
      return;
    }

    setState(() => isLoading = true);
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        _handleTokenExpired();
        return;
      }

      final response = await http.patch(
        Uri.parse('${ApiConfig.baseUrl}/auth/users/me/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'first_name': firstName.text,
          'last_name': lastName.text,
          'phone_number': phone.text,
        }),
      );

      if (response.statusCode == 200) {
        setState(() => isEditingProfile = false);
        _showSuccessSnackbar("Profile updated successfully");
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        _showErrorSnackbar("Failed to update profile (${response.statusCode})");
      }
    } catch (e) {
      _showErrorSnackbar("Network error");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchContacts() async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        _handleTokenExpired();
        return;
      }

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
    } catch (e) {
      debugPrint("Error fetching contacts: $e");
    }
  }

  Future<void> _addContact(int userId, String customName) async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        _handleTokenExpired();
        return;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/emergency-contacts/'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'contact': userId,
          'relation': customName
        }),
      );

      if (response.statusCode == 201) {
        _fetchContacts();
        if (mounted) Navigator.pop(context);
        _showSuccessSnackbar("Contact added successfully");
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      } else {
        _showErrorSnackbar("Failed to add contact (${response.statusCode})");
      }
    } catch (e) {
      _showErrorSnackbar("Network error");
    }
  }

  Future<void> _deleteContact(int id) async {
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        _handleTokenExpired();
        return;
      }

      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/api/emergency-contacts/$id/'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 204) {
        _fetchContacts();
        _showSuccessSnackbar("Contact removed");
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      }
    } catch (e) {
      debugPrint("Error deleting contact: $e");
    }
  }

  Future<List<dynamic>> _searchUsers(String emailQuery) async {
    if (emailQuery.isEmpty) return [];
    try {
      final token = await storage.read(key: 'authToken');
      if (token == null) {
        return [];
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/users/search/?email=$emailQuery'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      }
    } catch (e) {
      debugPrint("Error searching users: $e");
    }
    return [];
  }

  // ==================== HELPER METHODS ====================

  void _showSuccessSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  void _showErrorSnackbar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _handleTokenExpired() async {
    // Clear all auth data
    await storage.delete(key: 'authToken');
    await storage.delete(key: 'rememberMe');
    await storage.delete(key: 'loginTimestamp');

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
            (route) => false,
      );
    }
  }

  bool _validatePhoneNumber(String phone) {
    // Allow empty or only numbers, plus sign, hyphens, parentheses, and spaces
    if (phone.isEmpty) return true; // Allow empty

    final phoneRegex = RegExp(r'^[\d\s\+\-\(\)]+$');
    return phoneRegex.hasMatch(phone);
  }

  // ==================== UI ====================

  @override
  Widget build(BuildContext context) {
    if (isLoading && contacts.isEmpty && email.text.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Override back button to go to home page
    return WillPopScope(
      onWillPop: () async {
        // Navigate to home page instead of going back
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainScreen()),
              (route) => false,
        );
        return false; // Prevent default back behavior
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const MainScreen()),
                    (route) => false,
              );
            },
          ),
          title: const Text(
            "Profile",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _profileCard(),
                const SizedBox(height: 18),
                _buildTabs(),
                const SizedBox(height: 20),
                _buildSelectedTab(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12),
        ],
      ),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 50,
            backgroundColor: Color(0xFF4A7FF7),
            child: Icon(Icons.person, color: Colors.white, size: 50),
          ),
          const SizedBox(height: 16),
          Text(
            "${firstName.text} ${lastName.text}".trim().isEmpty ? "User" : "${firstName.text} ${lastName.text}",
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            email.text,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 10),
          if (selectedTab == 0) // Only show Save/Edit in Profile tab
            TextButton.icon(
              onPressed: () {
                if (isEditingProfile) {
                  _saveProfile();
                } else {
                  setState(() => isEditingProfile = true);
                }
              },
              icon: isLoading
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(isEditingProfile ? Icons.save : Icons.edit, color: primary),
              label: Text(
                isEditingProfile ? "Save Profile" : "Edit Profile",
                style: TextStyle(color: primary, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    final List<String> titles = ["Profile", "Contacts", "Settings"];

    return Row(
      children: List.generate(3, (index) {
        bool active = selectedTab == index;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              selectedTab = index;
              isEditingProfile = false; // Reset edit mode when switching
            }),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: active ? primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                titles[index],
                style: TextStyle(
                  color: active ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSelectedTab() {
    if (selectedTab == 0) return _profileTab();
    if (selectedTab == 1) return _contactsTab();
    return _settingsTab();
  }

  Widget _profileTab() {
    return Form(
      key: _profileFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _inputField("First Name", firstName, validator: (value) {
            if (value == null || value.isEmpty) {
              return "First name is required";
            }
            return null;
          }),
          _inputField("Last Name", lastName, validator: (value) {
            if (value == null || value.isEmpty) {
              return "Last name is required";
            }
            return null;
          }),
          _inputField("Phone", phone, validator: (value) {
            if (value != null && value.isNotEmpty && !_validatePhoneNumber(value)) {
              return "Enter a valid phone number (only numbers, +, -, (, ))";
            }
            return null;
          }),
          _inputField("Email (Read Only)", email, readOnlyAlways: true),
        ],
      ),
    );
  }

  Widget _inputField(String label, TextEditingController controller, {
    bool readOnlyAlways = false,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextFormField(
            controller: controller,
            readOnly: readOnlyAlways || !isEditingProfile,
            decoration: const InputDecoration.collapsed(hintText: ""),
            style: TextStyle(
              color: readOnlyAlways || !isEditingProfile
                  ? Colors.grey.shade600
                  : Colors.black,
            ),
            validator: validator,
            keyboardType: label.contains("Phone")
                ? TextInputType.phone
                : TextInputType.text,
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _contactsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (contacts.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text("No emergency contacts yet.", style: TextStyle(color: Colors.grey)),
          ),

        ...contacts.map((contact) {
          final contactId = contact['id'];
          final relation = contact['relation'];
          final cUser = contact['contact'];

          String displayName = "Contact";
          String displayPhone = "N/A";

          if (cUser is Map) {
            displayName = "${cUser['first_name']} ${cUser['last_name']}";
            displayPhone = cUser['phone_number'] ?? "N/A";
          } else {
            displayName = "User ID: $cUser";
          }

          return _contactCard(contactId, displayName, relation);
        }).toList(),

        const SizedBox(height: 12),
        _primaryButton("Add New Contact", onTap: _showSearchUserDialog),
      ],
    );
  }

  Widget _contactCard(int id, String name, String customName) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFFEFF6FF),
            child: Text(
              name.isNotEmpty ? name.substring(0, 1).toUpperCase() : "?",
              style: const TextStyle(color: Color(0xFF4A7FF7), fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(customName, style: TextStyle(color: Colors.grey.shade600)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => _deleteContact(id),
          ),
        ],
      ),
    );
  }

  // ================== SEARCH/ADD CONTACT DIALOG ==================
  void _showSearchUserDialog() {
    final TextEditingController searchController = TextEditingController();
    final TextEditingController customNameController = TextEditingController();
    List<dynamic> searchResults = [];
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text("Add Emergency Contact"),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Search user by email to add them:", style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          decoration: const InputDecoration(hintText: "Enter email", border: OutlineInputBorder()),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () async {
                          if (searchController.text.isEmpty) return;
                          setStateDialog(() => isSearching = true);
                          final results = await _searchUsers(searchController.text);
                          setStateDialog(() {
                            searchResults = results;
                            isSearching = false;
                          });
                        },
                      )
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isSearching) const LinearProgressIndicator(),
                  if (!isSearching && searchResults.isNotEmpty)
                    Container(
                      height: 150,
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                      child: ListView.separated(
                        itemCount: searchResults.length,
                        separatorBuilder: (_,__) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final user = searchResults[idx];
                          return ListTile(
                            title: Text(user['email']),
                            subtitle: Text("${user['first_name']} ${user['last_name']}"),
                            trailing: const Icon(Icons.add_circle_outline, color: Colors.blue),
                            onTap: () {
                              // Prompt for custom name then add
                              customNameController.text = "";
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text("Add ${user['first_name']}?"),
                                  content: TextField(
                                    controller: customNameController,
                                    decoration: const InputDecoration(labelText: "Custom Name"),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx); // Close custom name dialog
                                        _addContact(user['id'], customNameController.text);
                                      },
                                      child: const Text("Confirm"),
                                    )
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
                    )
                  else if (!isSearching && searchController.text.isNotEmpty)
                    const Text("No users found", style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close")),
            ],
          );
        },
      ),
    );
  }

  // =================== SETTINGS ===================
  Widget _settingsTab() {
    return Column(
      children: [
        _settingButton(
          title: "Change Password",
          description: "Update your account password",
          icon: Icons.lock_outline,
          onTap: _showChangePasswordDialog,
        ),
        _settingSwitchWithDescription(
          title: "Share Location",
          description: "Allow app to use your live location",
          value: liveLocation,
          onChanged: (v) => setState(() => liveLocation = v),
        ),
        const SizedBox(height: 20),
        _logoutButton(),
      ],
    );
  }

  Widget _settingButton({
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _settingSwitchWithDescription({
    required String title,
    required String description,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const Spacer(),
              Switch(value: value, onChanged: onChanged, activeColor: primary),
            ],
          ),
          const SizedBox(height: 4),
          Text(description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        ],
      ),
    );
  }

  // =================== CHANGE PASSWORD DIALOG ===================
  void _showChangePasswordDialog() {
    final TextEditingController oldPass = TextEditingController();
    final TextEditingController newPass = TextEditingController();
    final TextEditingController confirmPass = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("Change Password"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldPass,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Current Password"),
              ),
              TextField(
                controller: newPass,
                obscureText: true,
                decoration: const InputDecoration(labelText: "New Password"),
              ),
              TextField(
                controller: confirmPass,
                obscureText: true,
                decoration: const InputDecoration(labelText: "Confirm New Password"),
              ),
              if (isLoading) const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(),
              )
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                if (newPass.text != confirmPass.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Passwords do not match"), backgroundColor: Colors.red),
                  );
                  return;
                }

                setStateDialog(() => isLoading = true);
                try {
                  final token = await storage.read(key: 'authToken');
                  if (token == null) {
                    _handleTokenExpired();
                    return;
                  }

                  final response = await http.post(
                    Uri.parse('${ApiConfig.baseUrl}/auth/users/set_password/'),
                    headers: {
                      'Authorization': 'Bearer $token',
                      'Content-Type': 'application/json',
                    },
                    body: json.encode({
                      'current_password': oldPass.text,
                      'new_password': newPass.text,
                    }),
                  );

                  if (response.statusCode == 204) {
                    if (mounted) Navigator.pop(context);
                    _showSuccessSnackbar("Password changed successfully");
                  } else {
                    _showErrorSnackbar("Failed (${response.statusCode})");
                  }
                } catch (e) {
                  _showErrorSnackbar("Network error");
                } finally {
                  setStateDialog(() => isLoading = false);
                }
              },
              child: const Text("Change"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryButton(String text, {VoidCallback? onTap}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          // Clear ALL user data
          await storage.delete(key: 'authToken');
          await storage.delete(key: 'rememberMe');
          await storage.delete(key: 'loginTimestamp');

          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginPage()),
                  (route) => false,
            );
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: const Text("Logout", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
    );
  }
}