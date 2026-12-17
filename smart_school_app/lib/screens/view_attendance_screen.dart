import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ViewAttendanceScreen extends StatefulWidget {
  final String role;
  final int userId;

  const ViewAttendanceScreen({
    super.key,
    required this.role,
    required this.userId,
  });

  @override
  State<ViewAttendanceScreen> createState() => _ViewAttendanceScreenState();
}

class _ViewAttendanceScreenState extends State<ViewAttendanceScreen> {
  List attendanceList = [];
  bool isLoading = true;
  String message = '';

  bool get isAdmin => widget.role.toLowerCase() == "admin";

  @override
  void initState() {
    super.initState();
    fetchAttendance();
  }

  Future<void> fetchAttendance() async {
    try {
      setState(() {
        isLoading = true;
        message = '';
      });

      String url = "";

      if (widget.role.toLowerCase() == "admin") {
        url = 'http://127.0.0.1:5000/api/attendance';
      } else if (widget.role.toLowerCase() == "teacher") {
        url = 'http://127.0.0.1:5000/api/attendance/history/${widget.userId}';
      } else if (widget.role.toLowerCase() == "student") {
        url = 'http://127.0.0.1:5000/api/attendance/student/${widget.userId}';
      } else {
        setState(() {
          message = 'Invalid role';
          isLoading = false;
        });
        return;
      }

      final response = await http.get(Uri.parse(url));
      final data = jsonDecode(response.body);

      setState(() {
        attendanceList = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        message = 'Failed to load attendance records';
        isLoading = false;
      });
    }
  }

  Future<void> deleteStudentAttendance(int studentId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Student Attendance"),
        content: const Text(
          "Are you sure you want to delete all attendance records of this student?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete),
            label: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final response = await http.delete(
      Uri.parse('http://127.0.0.1:5000/api/attendance/student/$studentId'),
    );

    final data = jsonDecode(response.body);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data["message"] ?? "Student attendance deleted")),
    );

    fetchAttendance();
  }

  Future<void> deleteAllAttendance() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete All Attendance"),
        content: const Text(
          "Are you sure you want to delete ALL attendance records? This action cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_forever),
            label: const Text("Delete All"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final response = await http.delete(
      Uri.parse('http://127.0.0.1:5000/api/attendance'),
    );

    final data = jsonDecode(response.body);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(data["message"] ?? "All attendance deleted")),
    );

    fetchAttendance();
  }

  String formatDate(dynamic rawDate) {
    if (rawDate == null) return "N/A";

    try {
      final raw = rawDate.toString();

      // Prevent timezone conversion issue
      final dateOnly = raw.split('T')[0];

      final parts = dateOnly.split('-');

      if (parts.length != 3) {
        return raw;
      }

      const months = {
        '01': 'Jan',
        '02': 'Feb',
        '03': 'Mar',
        '04': 'Apr',
        '05': 'May',
        '06': 'Jun',
        '07': 'Jul',
        '08': 'Aug',
        '09': 'Sep',
        '10': 'Oct',
        '11': 'Nov',
        '12': 'Dec',
      };

      return "${parts[2]} ${months[parts[1]]} ${parts[0]}";
    } catch (e) {
      return rawDate.toString();
    }
  }

  Widget statusBadge(String status) {
    final bool isPresent = status == "Present";
    final Color color = isPresent ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget attendanceRecordTile(dynamic item) {
    final status = item['status'] ?? 'N/A';
    final bool isPresent = status == "Present";
    final Color color = isPresent ? Colors.green : Colors.red;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Icon(isPresent ? Icons.check_circle : Icons.cancel, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDate(item['attendance_date']),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "Remarks: ${item['remarks'] ?? 'None'}",
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          statusBadge(status),
        ],
      ),
    );
  }

  Widget studentAttendanceCard(dynamic student, List records) {
    final lastStatus = records.isNotEmpty
        ? records.first['status'] ?? 'N/A'
        : 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: Colors.blue.withOpacity(0.10),
          child: const Icon(Icons.person, color: Colors.blue),
        ),
        title: Text(
          student['student_name'] ?? 'Unknown Student',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            "Roll: ${student['roll_no'] ?? 'N/A'} | "
            "${student['class_name'] ?? 'N/A'}",
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            statusBadge(lastStatus),

            if (isAdmin)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == "delete") {
                    deleteStudentAttendance(student['student_id']);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: "delete",
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red),
                        SizedBox(width: 10),
                        Text("Delete Attendance"),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        children: records.map((item) {
          return attendanceRecordTile(item);
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Map<String, Map<String, List<dynamic>>> groupedByClass = {};

    for (var item in attendanceList) {
      final className = item['class_name'] ?? 'Unknown Class';

      final studentKey =
          "${item['student_name'] ?? 'Unknown'}-${item['roll_no'] ?? 'N/A'}";

      groupedByClass.putIfAbsent(className, () => {});

      groupedByClass[className]!.putIfAbsent(studentKey, () => []);

      groupedByClass[className]![studentKey]!.add(item);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text("Attendance Records"),
        centerTitle: true,
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: "Delete All Attendance",
              icon: const Icon(Icons.delete_sweep),
              onPressed: attendanceList.isEmpty ? null : deleteAllAttendance,
            ),
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: fetchAttendance,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : message.isNotEmpty
          ? Center(child: Text(message))
          : attendanceList.isEmpty
          ? const Center(
              child: Text(
                "No attendance records found",
                style: TextStyle(fontSize: 16),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                children: groupedByClass.entries.map((classEntry) {
                  final className = classEntry.key;
                  final students = classEntry.value;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 12, top: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2196F3), Color(0xFF673AB7)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.class_, color: Colors.white),
                            const SizedBox(width: 10),
                            Text(
                              className,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),

                      ...students.entries.map((studentEntry) {
                        final records = studentEntry.value;
                        final student = records.first;

                        return studentAttendanceCard(student, records);
                      }).toList(),
                    ],
                  );
                }).toList(),
              ),
            ),
    );
  }
}
