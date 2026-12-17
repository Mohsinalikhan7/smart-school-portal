import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class PendingPaymentsScreen extends StatefulWidget {
  const PendingPaymentsScreen({super.key});

  @override
  State<PendingPaymentsScreen> createState() => _PendingPaymentsScreenState();
}

class _PendingPaymentsScreenState extends State<PendingPaymentsScreen> {
  List payments = [];
  bool isLoading = true;
  String message = '';

  @override
  void initState() {
    super.initState();
    fetchPendingPayments();
  }

  Future<void> fetchPendingPayments() async {
    setState(() {
      isLoading = true;
      message = '';
    });

    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/payments/pending'),
      );

      final data = jsonDecode(response.body);

      setState(() {
        payments = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        message = 'Failed to load pending payments';
        isLoading = false;
      });
    }
  }

  Future<void> approvePayment(int paymentId) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/payments/approve'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"payment_id": paymentId}),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(data['message'] ?? 'Payment approved successfully'),
          ),
        );

        Navigator.pop(context, true);
      } else {
        setState(() {
          message = data['message'] ?? 'Payment approval failed';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error approving payment';
      });
    }
  }

  String formatDate(dynamic rawDate) {
    if (rawDate == null) return 'N/A';

    try {
      final dt = DateTime.parse(rawDate.toString()).toLocal();
      return DateFormat('dd MMM yyyy • hh:mm a').format(dt);
    } catch (e) {
      return 'Invalid Date';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Payments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchPendingPayments,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(message),
                  ),
                Expanded(
                  child: payments.isEmpty
                      ? const Center(child: Text('No pending payments'))
                      : ListView.builder(
                          itemCount: payments.length,
                          itemBuilder: (context, index) {
                            final payment = payments[index];

                            return Card(
                              margin: const EdgeInsets.all(10),
                              child: ListTile(
                                title: Text(
                                  'Student: ${payment['student_name'] ?? 'Unknown'}',
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Student ID: ${payment['student_id'] ?? 'N/A'}',
                                    ),
                                    Text('Payment ID: ${payment['id']}'),
                                    Text('Fee ID: ${payment['fee_id']}'),
                                    Text(
                                      'Month: ${payment['fee_month'] ?? 'N/A'}',
                                    ),
                                    Text('Amount: ${payment['amount_paid']}'),
                                    Text('Status: ${payment['status']}'),
                                    Text(
                                      'Date: ${formatDate(payment['payment_date'])}',
                                    ),
                                  ],
                                ),
                                trailing: ElevatedButton(
                                  onPressed: () {
                                    approvePayment(payment['id']);
                                  },
                                  child: const Text('Approve'),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
