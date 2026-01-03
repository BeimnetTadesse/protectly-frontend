import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '/pages/main_screen.dart';
import 'package:Protectly/core/api.dart'; // ✅ dynamic API import

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final storage = const FlutterSecureStorage();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeToTerms = false;
  bool _loading = false;
  String _message = "";

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF4A7FF7);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 60),
              // Logo + App Name
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/images/protectly.png', height: 45),
                  const SizedBox(width: 10),
                  const Text(
                    "Protectly",
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 45),
              const Text("Create Account",
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text("Sign up to continue",
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                  textAlign: TextAlign.center),
              const SizedBox(height: 30),

              // Full Name
              _buildTextField(
                  controller: _fullNameController,
                  hint: "Full Name",
                  icon: Icons.person_outline),
              const SizedBox(height: 20),

              // Email
              _buildTextField(
                  controller: _emailController,
                  hint: "Email",
                  icon: Icons.email_outlined,
                  keyboard: TextInputType.emailAddress),
              const SizedBox(height: 20),

              // Password
              _buildTextField(
                  controller: _passwordController,
                  hint: "Password",
                  icon: Icons.lock_outline,
                  obscure: _obscurePassword,
                  toggleObscure: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  }),
              const SizedBox(height: 20),

              // Confirm Password
              _buildTextField(
                  controller: _confirmPasswordController,
                  hint: "Confirm Password",
                  icon: Icons.lock_outline,
                  obscure: _obscureConfirmPassword,
                  toggleObscure: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  }),
              const SizedBox(height: 20),

              // Terms Checkbox
              Row(
                children: [
                  Checkbox(
                    value: _agreeToTerms,
                    onChanged: (val) => setState(() => _agreeToTerms = val ?? false),
                    activeColor: primaryColor,
                  ),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(fontSize: 14, color: Colors.black),
                        children: [
                          const TextSpan(text: "I agree to the "),
                          TextSpan(
                              text: "Terms of Service",
                              style: const TextStyle(color: primaryColor)),
                          const TextSpan(text: " and "),
                          TextSpan(
                              text: "Privacy Policy",
                              style: const TextStyle(color: primaryColor)),
                        ],
                      ),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 20),

              // Message
              if (_message.isNotEmpty)
                Text(_message,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center),
              const SizedBox(height: 10),

              // Create Account Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_agreeToTerms && !_loading) ? _handleCreateAccount : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: _agreeToTerms ? Colors.white : Colors.grey[400],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _loading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                      : const Text("Create Account",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 25),

              // Already have an account
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account? ",
                      style: TextStyle(fontSize: 15)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Text("Sign In",
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: primaryColor)),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
      {required TextEditingController controller,
        required String hint,
        required IconData icon,
        TextInputType keyboard = TextInputType.text,
        bool obscure = false,
        VoidCallback? toggleObscure}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
          color: const Color(0xFFF2F3F5),
          borderRadius: BorderRadius.circular(14)),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          icon: Icon(icon),
          suffixIcon: toggleObscure != null
              ? IconButton(
              icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
              onPressed: toggleObscure)
              : null,
        ),
      ),
    );
  }

  Future<void> _handleCreateAccount() async {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password != confirmPassword) {
      setState(() => _message = "Passwords do not match");
      return;
    }

    setState(() {
      _loading = true;
      _message = "";
    });

    try {
      // 1️⃣ Register user
      final registerResponse = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/auth/users/"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "password": password,
          "re_password": confirmPassword,
          "first_name": fullName.split(' ').first,
          "last_name": fullName.split(' ').length > 1
              ? fullName.split(' ').sublist(1).join(' ')
              : "",
          "username": email.split('@').first,
        }),
      );

      if (registerResponse.statusCode == 201) {
        // 2️⃣ Auto-login after registration
        final loginResponse = await http.post(
          Uri.parse("${ApiConfig.baseUrl}/auth/jwt/create/"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"email": email, "password": password}),
        );

        if (loginResponse.statusCode == 200 && mounted) {
          final data = jsonDecode(loginResponse.body);
          final token = data['access'];

          // ✅ Save token to secure storage
          await storage.write(key: 'authToken', value: token);

          // Navigate to main screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainScreen()),
          );
        } else {
          setState(() =>
          _message = "Login failed after registration: ${loginResponse.body}");
        }
      } else {
        setState(() =>
        _message = "Registration failed: ${registerResponse.body}");
      }
    } catch (e) {
      setState(() => _message = "Error: $e");
    } finally {
      setState(() => _loading = false);
    }
  }
}
