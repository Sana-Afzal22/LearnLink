
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'find_learners_screen.dart';
import 'received_requests_screen.dart';
import 'sent_requests_screen.dart';
import 'my_learners_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('auth_token');

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('LearnLink Dashboard'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),

      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                'LearnLink',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Home
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () {
                Navigator.pop(context);
              },
            ),

            // Find Learners
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Find Learners'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FindLearnersScreen(),
                  ),
                );
              },
            ),

            // Received Requests
            ListTile(
              leading: const Icon(Icons.mark_email_unread),
              title: const Text('Received Requests'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ReceivedRequestsScreen(),
                  ),
                );
              },
            ),

            // Sent Requests
            ListTile(
              leading: const Icon(Icons.send),
              title: const Text('Sent Requests'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SentRequestsScreen(),
                  ),
                );
              },
            ),

            // My Learners
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('My Learners'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyLearnersScreen(),
                  ),
                );
              },
            ),

            // My Chats (will be connected later)
            ListTile(
              leading: const Icon(Icons.chat),
              title: const Text('My Chats'),
              onTap: () {
                Navigator.pop(context);
              },
            ),

            const Divider(),

            // Logout
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () => logout(context),
            ),
          ],
        ),
      ),

      body: const Center(
        child: Text(
          'Welcome to LearnLink!',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
