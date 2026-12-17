import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';

class FeesScreen extends StatefulWidget {
  final String role;
  final int userId;

  const FeesScreen({super.key, required this.role, required this.userId});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  final TextEditingController rollNoController = TextEditingController();

  List fees = [];
  bool isLoading = false;
  String message = '';

  bool get isStudent => widget.role.toLowerCase() == 'student';

  @override
  void initState() {
    super.initState();
    if (isStudent) fetchFees();
  }

  @override
  void dispose() {
    rollNoController.dispose();
    super.dispose();
  }

  Future<void> fetchFees() async {
    String url;

    if (isStudent) {
      url = 'http://127.0.0.1:5000/api/fees/student/${widget.userId}';
    } else {
      final rollNo = rollNoController.text.trim();

      if (rollNo.isEmpty) {
        setState(() {
          message = "Enter Roll Number";
          fees = [];
        });
        return;
      }

      url = 'http://127.0.0.1:5000/api/fees/roll/$rollNo';
    }

    setState(() {
      isLoading = true;
      message = '';
    });

    try {
      final response = await http.get(Uri.parse(url));
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          fees = data;
          isLoading = false;
        });
      } else {
        setState(() {
          fees = [];
          message = data['message'] ?? "Failed to load fees";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        fees = [];
        message = "Failed to load fees";
        isLoading = false;
      });
    }
  }

  Future<void> requestPayment(
    int feeId,
    String amount,
    double remainingFee,
  ) async {
    if (!isStudent) return;

    final enteredAmount = double.tryParse(amount.trim());

    if (enteredAmount == null || enteredAmount <= 0) {
      setState(() => message = "Enter a valid payment amount");
      return;
    }

    if (enteredAmount > remainingFee) {
      setState(() => message = "Amount cannot exceed remaining fee");
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/payments/request'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"fee_id": feeId, "amount_paid": enteredAmount}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        await fetchFees();
        setState(() => message = data['message'] ?? 'Payment request sent');
      } else {
        setState(() => message = data['message'] ?? 'Payment request failed');
      }
    } catch (e) {
      setState(() => message = 'Error sending payment request');
    }
  }

  void showPaymentDialog(int feeId, double remainingFee) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Send Payment Request"),
          content: TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: "Enter amount",
              helperText:
                  "Remaining fee: Rs. ${remainingFee.toStringAsFixed(0)}",
              border: const OutlineInputBorder(),
              prefixText: "Rs. ",
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.send),
              label: const Text("Send Request"),
              onPressed: () async {
                await requestPayment(
                  feeId,
                  amountController.text,
                  remainingFee,
                );

                if (mounted) Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  String formatDate(dynamic rawDate) {
    if (rawDate == null || rawDate.toString().isEmpty) return 'N/A';

    try {
      final raw = rawDate.toString().split('T')[0];
      final parts = raw.split('-');

      if (parts.length != 3) return rawDate.toString();

      final date = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );

      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return 'N/A';
    }
  }

  double getAmount(dynamic value) {
    return double.tryParse(value.toString()) ?? 0;
  }

  Widget buildAdminSearchBox() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Search Student Fees",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: rollNoController,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => fetchFees(),
            decoration: InputDecoration(
              hintText: "Enter Roll Number",
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Colors.blue, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: fetchFees,
              icon: const Icon(Icons.receipt_long),
              label: const Text(
                "Load Student Fees",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                elevation: 3,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFeeInfo(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  Widget buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.18),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFeeCard(Map fee) {
    final formattedDueDate = formatDate(fee['due_date']);
    final total = getAmount(fee['total_fee']);
    final paid = getAmount(fee['paid_amount']);
    final remaining = getAmount(fee['remaining_fee']);
    final pending = getAmount(fee['pending_amount']);

    final bool isPaid = remaining <= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isStudent)
              Text(
                "${fee['student_name'] ?? 'Student'} • Roll: ${fee['roll_no'] ?? 'N/A'}",
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (!isStudent) const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  fee['fee_month']?.toString() ?? 'Current Month',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? Colors.green.shade100
                        : Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isPaid ? "Paid" : "Pending",
                    style: TextStyle(
                      color: isPaid ? Colors.green : Colors.orange.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: buildFeeInfo(
                    "Total Fee",
                    "Rs. ${total.toStringAsFixed(0)}",
                  ),
                ),
                Expanded(
                  child: buildFeeInfo("Paid", "Rs. ${paid.toStringAsFixed(0)}"),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: buildFeeInfo(
                    "Pending Request",
                    "Rs. ${pending.toStringAsFixed(0)}",
                  ),
                ),
                Expanded(
                  child: buildFeeInfo(
                    "Remaining",
                    "Rs. ${remaining.toStringAsFixed(0)}",
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            buildFeeInfo("Due Date", formattedDueDate),

            const SizedBox(height: 18),

            if (isStudent)
              isPaid
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          "Fee Paid",
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.payment),
                        label: const Text("Pay Fee"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          showPaymentDialog(fee['id'], remaining);
                        },
                      ),
                    ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double totalFee = 0;
    double totalPaid = 0;
    double totalRemaining = 0;

    for (var fee in fees) {
      totalFee += getAmount(fee['total_fee']);
      totalPaid += getAmount(fee['paid_amount']);
      totalRemaining += getAmount(fee['remaining_fee']);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text(isStudent ? "My Fees" : "Fees Management"),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: fetchFees,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!isStudent) buildAdminSearchBox(),
            if (!isStudent) const SizedBox(height: 20),

            if (fees.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    SizedBox(
                      width: 220,
                      child: buildSummaryCard(
                        "Total Fees",
                        "Rs. ${totalFee.toStringAsFixed(0)}",
                        Icons.account_balance_wallet,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 220,
                      child: buildSummaryCard(
                        "Paid Amount",
                        "Rs. ${totalPaid.toStringAsFixed(0)}",
                        Icons.check_circle,
                        Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 220,
                      child: buildSummaryCard(
                        "Remaining",
                        "Rs. ${totalRemaining.toStringAsFixed(0)}",
                        Icons.warning_amber_rounded,
                        Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),

            if (fees.isNotEmpty) const SizedBox(height: 20),

            if (message.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.blue.shade900,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : fees.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 70,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            "No fees found",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isStudent
                                ? "Your monthly fees will appear automatically."
                                : "Search a student roll number to view fees.",
                            style: TextStyle(color: Colors.grey.shade500),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: fees.length,
                      itemBuilder: (context, index) {
                        return buildFeeCard(fees[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
