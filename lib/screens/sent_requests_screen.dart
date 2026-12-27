
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SentRequestsScreen extends StatefulWidget {
  const SentRequestsScreen({super.key});

  @override
  State<SentRequestsScreen> createState() =>
      _SentRequestsScreenState();
}

class _SentRequestsScreenState extends State<SentRequestsScreen> {
  List<dynamic> requests = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchRequests();
  }

  // Safely extract list from JSON response
  List<dynamic> extractList(dynamic decoded) {
    if (decoded is List) {
      return decoded;
    }

    if (decoded is Map) {
      final result = decoded['data'];

      if (result is List) {
        return result;
      }

      if (result is Map) {
        return extractList(result);
      }
    }

    return [];
  }

  Future<void> fetchRequests() async {
    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.get(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/connections/sent',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final requestList = extractList(decoded);

        if (!mounted) return;

        setState(() {
          requests = requestList;
          isLoading = false;
        });
      } else {
        throw Exception(
          decoded is Map
              ? decoded['message'] ?? 'Unable to load sent requests'
              : 'Unable to load sent requests',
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

  Future<void> cancelRequest(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.post(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/connections/$id/cancel',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decoded is Map
                ? decoded['message'] ?? 'Request cancelled'
                : 'Request cancelled',
          ),
        ),
      );

      if (response.statusCode == 200) {
        fetchRequests();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sent Requests'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : requests.isEmpty
              ? const Center(
                  child: Text('No sent requests'),
                )
              : ListView.builder(
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final request = requests[index];

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          request['name']?.toString() ??
                              'Unknown Learner',
                        ),
                        subtitle: Text(
                          request['email']?.toString() ?? '',
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.cancel,
                            color: Colors.red,
                          ),
                          tooltip: 'Cancel Request',
                          onPressed: () {
                            cancelRequest(
                              int.parse(request['id'].toString()),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
