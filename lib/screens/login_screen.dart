
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'signup_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;

  Future<void> registerDeviceToken(String laravelToken) async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();

      if (fcmToken == null) {
        debugPrint('FCM token not available');
        return;
      }

      final response = await http.post(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/device-token',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $laravelToken',
        },
        body: {
          'token': fcmToken,
          'device_type': 'android',
        },
      );

      if (response.statusCode == 200) {
        debugPrint('FCM device token saved');
      } else {
        debugPrint('FCM token save failed: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('FCM registration error: $e');
    }
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email and password'),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      // Step 1: Laravel login
      final response = await http.post(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/login',
        ),
        headers: {
          'Accept': 'application/json',
        },
        body: {
          'email': emailController.text.trim(),
          'password': passwordController.text,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode != 200 || data['token'] == null) {
        throw Exception(data['message'] ?? 'Login failed');
      }

      final laravelToken = data['token'].toString();

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('auth_token', laravelToken);

      // Step 2: Get Firebase custom token
      final firebaseResponse = await http.get(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/firebase/token',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $laravelToken',
        },
      );

      final firebaseData = jsonDecode(firebaseResponse.body);

      if (firebaseResponse.statusCode != 200 ||
          firebaseData['firebase_token'] == null) {
        throw Exception(
          firebaseData['message'] ?? 'Firebase token failed',
        );
      }

      // Step 3: Firebase login
      await FirebaseAuth.instance.signInWithCustomToken(
        firebaseData['firebase_token'].toString(),
      );

      // Step 4: Save FCM device token in Laravel
      await registerDeviceToken(laravelToken);

      if (!mounted) return;

      // Step 5: Open Home Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LearnLink Login'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Welcome Back!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : login,
                child: isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Login'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SignupScreen(),
                  ),
                );
              },
              child: const Text(
                "Don't have an account? Sign Up",
              ),
            ),
          ],
        ),
      ),
    );
  }
}
