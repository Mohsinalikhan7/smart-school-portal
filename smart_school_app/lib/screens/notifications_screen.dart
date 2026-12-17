import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class NotificationsScreen extends StatefulWidget {
  final String role;

  const NotificationsScreen({super.key, required this.role});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List notifications = [];
  bool isLoading = true;
  String message = '';

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> deleteNotification(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('http://127.0.0.1:5000/api/notifications/$id'),
      );

      if (response.statusCode == 200) {
        await fetchNotifications();

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Notification deleted')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to delete')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting notification')),
      );
    }
  }

  void confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Delete Notification"),
          content: const Text("Are you sure you want to delete this?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(context);
                deleteNotification(id);
              },
              child: const Text("Delete"),
            ),
          ],
        );
      },
    );
  }

  Future<void> fetchNotifications() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/notifications'),
      );

      final data = jsonDecode(response.body);

      setState(() {
        notifications = data;
        isLoading = false;
      });
    } catch (error) {
      setState(() {
        message = 'Failed to load notifications';
        isLoading = false;
      });
    }
  }

  Future<void> addNotification(String title, String messageText) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/notifications'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "title": title,
          "message": messageText,
          "admin_id": 1,
          "audience": "all",
        }),
      );

      if (response.statusCode == 201) {
        await fetchNotifications();
      } else {
        setState(() {
          message = 'Failed to add notification';
        });
      }
    } catch (e) {
      setState(() {
        message = 'Error adding notification';
      });
    }
  }

  void showAddNotificationDialog() {
    final titleController = TextEditingController();
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Add Notification"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: "Title"),
              ),
              TextField(
                controller: messageController,
                decoration: const InputDecoration(labelText: "Message"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                await addNotification(
                  titleController.text,
                  messageController.text,
                );
                if (mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text("Add"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = widget.role == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: showAddNotificationDialog,
              child: const Icon(Icons.add),
            )
          : null,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : message.isNotEmpty
          ? Center(child: Text(message))
          : ListView.builder(
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final item = notifications[index];

                String formattedDate = '';

                if (item['created_at'] != null) {
                  try {
                    final dt = DateTime.parse(
                      item['created_at'].toString(),
                    ).toLocal();
                    formattedDate = DateFormat(
                      'dd MMM yyyy • hh:mm a',
                    ).format(dt);
                  } catch (e) {
                    formattedDate = '';
                  }
                }

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(item['title'] ?? ''),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item['message'] ?? ''),
                        if (formattedDate.isNotEmpty)
                          Text(
                            "Sent: $formattedDate",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),

                    // ✅ ONLY ADMIN CAN SEE DELETE
                    trailing: isAdmin
                        ? IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => confirmDelete(item['id']),
                          )
                        : null,
                  ),
                );
              },
            ),
    );
  }
}
