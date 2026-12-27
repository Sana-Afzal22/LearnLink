
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ReceivedRequestsScreen extends StatefulWidget {
  const ReceivedRequestsScreen({super.key});

  @override
  State<ReceivedRequestsScreen> createState() =>
      _ReceivedRequestsScreenState();
}

class _ReceivedRequestsScreenState
    extends State<ReceivedRequestsScreen> {
  List<dynamic> requests = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchRequests();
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

  Future<void> fetchRequests() async {
    if (mounted) {
      setState(() => isLoading = true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.get(
        Uri.parse('https://learnlink.elevatewebcraft.com/api/connections/received'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final decoded = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (!mounted) return;

        setState(() {
          requests = extractList(decoded);
          isLoading = false;
        });
      } else {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Unable to load requests'
              : 'Unable to load requests',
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

  Future<void> updateRequest(int id, String action) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        throw Exception('Please login first');
      }

      final response = await http.post(
        Uri.parse(
          'https://learnlink.elevatewebcraft.com/api/connections/$id/$action',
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
                ? decoded['message']?.toString() ?? 'Request updated'
                : 'Request updated',
          ),
        ),
      );

      if (response.statusCode == 200) {
        await fetchRequests();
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
        title: const Text('Received Requests'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : requests.isEmpty
              ? const Center(child: Text('No received requests'))
              : ListView.builder(
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final request = requests[index];

                    // Laravel controller returns request_id
                    final requestId = int.tryParse(
                      request['request_id']?.toString() ?? '',
                    );

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          request['name']?.toString() ?? 'Unknown Learner',
                        ),
                        subtitle: Text(
                          request['email']?.toString() ?? '',
                        ),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              ),
                              tooltip: 'Accept',
                              onPressed: requestId == null
                                  ? null
                                  : () => updateRequest(
                                        requestId,
                                        'accept',
                                      ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.cancel,
                                color: Colors.red,
                              ),
                              tooltip: 'Decline',
                              onPressed: requestId == null
                                  ? null
                                  : () => updateRequest(
                                        requestId,
                                        'decline',
                                      ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
