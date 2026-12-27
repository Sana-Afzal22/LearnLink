
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FindLearnersScreen extends StatefulWidget {
  const FindLearnersScreen({super.key});

  @override
  State<FindLearnersScreen> createState() => _FindLearnersScreenState();
}

class _FindLearnersScreenState extends State<FindLearnersScreen> {
  List<dynamic> learners = [];
  bool isLoading = true;
  String searchText = '';
  Timer? searchTimer;

  static const String baseUrl =
      'https://learnlink.elevatewebcraft.com';

  @override
  void initState() {
    super.initState();
    fetchLearners();
  }

  Future<void> fetchLearners() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final uri = Uri.parse('$baseUrl/api/learners').replace(
        queryParameters: searchText.length >= 3
            ? {'search': searchText}
            : null,
      );

      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode == 200) {
        List<dynamic> learnerList = [];

        if (decoded is List) {
          learnerList = decoded;
        } else if (decoded is Map) {
          final result = decoded['data'];

          if (result is List) {
            learnerList = result;
          } else if (result is Map && result['data'] is List) {
            learnerList = result['data'];
          }
        }

        if (!mounted) return;

        setState(() {
          learners = learnerList;
          isLoading = false;
        });
      } else {
        throw Exception(
          decoded is Map
              ? decoded['message'] ?? 'Unable to load learners'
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

  void onSearchChanged(String value) {
    searchText = value.trim();
    searchTimer?.cancel();

    if (searchText.isNotEmpty && searchText.length < 3) {
      setState(() {
        learners = [];
        isLoading = false;
      });
      return;
    }

    searchTimer = Timer(
      const Duration(milliseconds: 400),
      fetchLearners,
    );
  }

  Future<void> sendRequest(int receiverId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/connections/send'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: {
          'receiver_id': receiverId.toString(),
        },
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data is Map
                ? data['message'] ??
                    (response.statusCode == 200
                        ? 'Request sent'
                        : 'Request failed')
                : 'Request failed',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  void dispose() {
    searchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Learners'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Type at least 3 letters to search',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    searchText = '';
                    searchTimer?.cancel();
                    fetchLearners();
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: onSearchChanged,
            ),
            const SizedBox(height: 20),
            if (searchText.isNotEmpty && searchText.length < 3)
              const Text('Please type at least 3 letters')
            else if (isLoading)
              const CircularProgressIndicator()
            else if (learners.isEmpty)
              const Text('No learners found')
            else
              Expanded(
                child: ListView.builder(
                  itemCount: learners.length,
                  itemBuilder: (context, index) {
                    final learner = learners[index];

                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          learner['name']?.toString() ?? 'No Name',
                        ),
                        subtitle: Text(
                          learner['email']?.toString() ?? '',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.person_add_alt_1,
                            color: Colors.blue,
                          ),
                          onPressed: () {
                            sendRequest(
                              int.parse(learner['id'].toString()),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
