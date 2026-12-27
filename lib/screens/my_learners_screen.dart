
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'chat_screen.dart';

class MyLearnersScreen extends StatefulWidget {
  const MyLearnersScreen({super.key});

  @override
  State<MyLearnersScreen> createState() => _MyLearnersScreenState();
}

class _MyLearnersScreenState extends State<MyLearnersScreen> {
  List<dynamic> learners = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMyLearners();
  }

  List<dynamic> extractList(dynamic decoded) {
    if (decoded is List) return decoded;

    if (decoded is Map) {
      final result = decoded['data'];
      if (result is List) return result;
      if (result is Map) return extractList(result);
    }

    return [];
  }

  Future<void> fetchMyLearners() async {
    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.get(
        Uri.parse('https://learnlink.elevatewebcraft.com/api/connections/my-learners'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (!mounted) return;

        setState(() {
          learners = extractList(decoded);
          isLoading = false;
        });
      } else {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Unable to load learners'
              : 'Unable to load learners',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Learners'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : learners.isEmpty
              ? const Center(child: Text('No connected learners yet'))
              : RefreshIndicator(
                  onRefresh: fetchMyLearners,
                  child: ListView.builder(
                    itemCount: learners.length,
                    itemBuilder: (context, index) {
                      final learner = learners[index];

                      return Card(
                        margin: const EdgeInsets.all(10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(
                            learner['name']?.toString() ?? 'Unknown Learner',
                          ),
                          subtitle: Text(
                            learner['email']?.toString() ?? '',
                          ),
                          trailing: ElevatedButton.icon(
                            icon: const Icon(Icons.chat),
                            label: const Text('Chat'),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatScreen(
                                    learnerId: learner['id'].toString(),
                                    learnerName:
                                        learner['name']?.toString() ??
                                            'Learner',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
