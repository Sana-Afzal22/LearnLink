
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  final String learnerId;
  final String learnerName;

  const ChatScreen({
    super.key,
    required this.learnerId,
    required this.learnerName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final messageController = TextEditingController();

  static const String baseUrl =
      'https://learnlink.elevatewebcraft.com';

  late final String currentUserId;
  late final String chatId;
  late final DocumentReference<Map<String, dynamic>> chatRef;
  late final Future<void> chatReady;

  bool isSending = false;

  @override
  void initState() {
    super.initState();

    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      currentUserId = '';
      chatId = '';
      chatRef = FirebaseFirestore.instance
          .collection('chats')
          .doc('_invalid');

      chatReady = Future.error(
        Exception('Firebase login required. Please login again.'),
      );

      return;
    }

    currentUserId = firebaseUser.uid;

    final ids = [currentUserId, widget.learnerId]..sort();

    chatId = '${ids[0]}_${ids[1]}';

    chatRef = FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId);

    debugPrint('========== CHAT DEBUG ==========');
    debugPrint('CURRENT FIREBASE UID: $currentUserId');
    debugPrint('OTHER LEARNER ID: ${widget.learnerId}');
    debugPrint('CHAT ID: $chatId');
    debugPrint('================================');

    chatReady = prepareChat();
  }

  Future<void> prepareChat() async {
    try {
      final snapshot = await chatRef.get();

      if (!snapshot.exists) {
        final ids = [currentUserId, widget.learnerId]..sort();

        await chatRef.set({
          'participants': ids,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        debugPrint('New chat created: $chatId');
      } else {
        final data = snapshot.data()!;

        final participants =
            List<String>.from(data['participants'] ?? []);

        debugPrint('EXISTING PARTICIPANTS: $participants');

        if (!participants.contains(currentUserId)) {
          throw Exception(
            'Your Firebase UID ($currentUserId) is not '
            'a participant in this chat. Existing participants: '
            '$participants',
          );
        }

        if (!participants.contains(widget.learnerId)) {
          throw Exception(
            'Other learner ID is not present in this chat. '
            'Please verify learner ID.',
          );
        }

        debugPrint('Chat access verified.');
      }
    } catch (e) {
      debugPrint('CHAT SETUP ERROR: $e');
      rethrow;
    }
  }

  Future<void> sendChatNotification(String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        debugPrint('Laravel login token not found.');
        return;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/api/notifications/chat'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'receiver_id': int.tryParse(widget.learnerId),
          'message': message,
        }),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        debugPrint('Chat notification successful.');
      } else {
        debugPrint(
          'Notification failed: ${response.statusCode}',
        );
        debugPrint('Response: ${response.body}');
      }
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  Future<void> sendMessage() async {
    final message = messageController.text.trim();

    if (message.isEmpty || isSending) return;

    setState(() => isSending = true);

    try {
      await chatRef.collection('messages').add({
        'senderId': currentUserId,
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
      });

      messageController.clear();

      debugPrint('Message sent successfully.');

      await sendChatNotification(message);
    } catch (e) {
      debugPrint('MESSAGE SEND ERROR: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Message failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isSending = false);
      }
    }
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.learnerName),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<void>(
        future: chatReady,
        builder: (context, setupSnapshot) {
          if (setupSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (setupSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Chat setup failed:\n${setupSnapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: chatRef
                      .collection('messages')
                      .orderBy('createdAt')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      debugPrint(
                        'MESSAGE STREAM ERROR: ${snapshot.error}',
                      );

                      return Center(
                        child: Text(
                          'Message loading failed:\n${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    if (snapshot.connectionState ==
                            ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final messages =
                        snapshot.data?.docs ?? [];

                    if (messages.isEmpty) {
                      return const Center(
                        child: Text(
                          'No messages yet. Start chatting!',
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final data = messages[index].data();

                        final isMine =
                            data['senderId'] == currentUserId;

                        return Align(
                          alignment: isMine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              vertical: 5,
                            ),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(
                              maxWidth: 260,
                            ),
                            decoration: BoxDecoration(
                              color: isMine
                                  ? Colors.blue
                                  : Colors.grey.shade300,
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Text(
                              data['text']?.toString() ?? '',
                              style: TextStyle(
                                color: isMine
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: messageController,
                        decoration: const InputDecoration(
                          hintText: 'Write a message...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed:
                          isSending ? null : sendMessage,
                      icon: const Icon(
                        Icons.send,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
