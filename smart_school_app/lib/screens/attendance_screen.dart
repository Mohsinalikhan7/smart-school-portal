import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AttendanceScreen extends StatefulWidget {
  final int teacherId;

  const AttendanceScreen({super.key, required this.teacherId});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List students = [];
  bool isLoading = true;
  Map<int, String> markedStudents = {};
  Map<int, String?> studentRemarks = {};

  @override
  void initState() {
    super.initState();
    fetchStudents();
  }

  String getPakistanDate() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5));
    return "${now.year.toString().padLeft(4, '0')}-"
        "${now.month.toString().padLeft(2, '0')}-"
        "${now.day.toString().padLeft(2, '0')}";
  }

  String getFormattedPakistanDate() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5));
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return "${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}";
  }

  Future<void> fetchStudents() async {
    setState(() => isLoading = true);

    try {
      final studentsResponse = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/attendance/students/${widget.teacherId}',
        ),
      );

      final todayResponse = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/attendance/today/${widget.teacherId}',
        ),
      );

      if (studentsResponse.statusCode == 200 &&
          todayResponse.statusCode == 200) {
        final studentsData = jsonDecode(studentsResponse.body);
        final todayData = jsonDecode(todayResponse.body);

        Map<int, String> todayMarked = {};
        Map<int, String?> todayRemarks = {};

        for (var item in todayData) {
          final int studentId = int.parse(item['student_id'].toString());
          final String status = item['status'].toString();
          final String? remarks = item['remarks'];

          todayMarked[studentId] = status;
          todayRemarks[studentId] = remarks;
        }

        setState(() {
          students = studentsData;
          markedStudents = todayMarked;
          studentRemarks = todayRemarks;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> markAttendance(
    int studentId,
    String status,
    String? remarks,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/attendance'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "student_id": studentId,
          "status": status,
          "remarks": remarks,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          markedStudents[studentId] = status;
          studentRemarks[studentId] = remarks;
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data["message"] ?? "Attendance saved"),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to save attendance"),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void showAbsentReasonDialog(int studentId) {
    final reasons = ["Sick Leave", "Not Informed", "Family Work", "Other"];

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Select Absent Reason",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...reasons.map((reason) {
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFEBEE),
                    child: Icon(Icons.info_outline, color: Colors.red),
                  ),
                  title: Text(reason),
                  onTap: () {
                    Navigator.pop(context);
                    markAttendance(studentId, "Absent", reason);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget statusBadge(String status, String? remarks) {
    final bool isPresent = status == "Present";
    final Color color = isPresent ? Colors.green : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
        if (remarks != null && remarks.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              remarks,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
      ],
    );
  }

  Widget summaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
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
                  Text(title, style: TextStyle(color: Colors.grey.shade700)),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget studentCard(dynamic student) {
    final int studentId = int.parse(student['id'].toString());
    final bool marked = markedStudents.containsKey(studentId);
    final String? status = markedStudents[studentId];
    final String? remarks = studentRemarks[studentId];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 9,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: marked
                ? Colors.green.withOpacity(0.12)
                : Colors.blue.withOpacity(0.12),
            child: Icon(
              marked ? Icons.check_circle : Icons.person,
              color: marked ? Colors.green : Colors.blue,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student['student_name'] ?? 'Unknown Student',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  "Roll: ${student['roll_no'] ?? 'N/A'}  |  ${student['class_name'] ?? ''}",
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          marked
              ? statusBadge(status!, remarks)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text("Present"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        markAttendance(studentId, "Present", null);
                      },
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text("Absent"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        showAbsentReasonDialog(studentId);
                      },
                    ),
                  ],
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = students.length;
    final marked = markedStudents.length;
    final present = markedStudents.values.where((v) => v == "Present").length;
    final absent = markedStudents.values.where((v) => v == "Absent").length;
    final remaining = total - marked;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text("Take Attendance"),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: fetchStudents,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : students.isEmpty
          ? const Center(child: Text("No assigned students found"))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.blue.shade600,
                          Colors.deepPurple.shade500,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.calendar_month,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Today Attendance",
                              style: TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              getFormattedPakistanDate(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      summaryCard("Total", "$total", Icons.groups, Colors.blue),
                      const SizedBox(width: 10),
                      summaryCard(
                        "Marked",
                        "$marked",
                        Icons.check_circle,
                        Colors.green,
                      ),
                      const SizedBox(width: 10),
                      summaryCard(
                        "Left",
                        "$remaining",
                        Icons.pending_actions,
                        Colors.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      summaryCard(
                        "Present",
                        "$present",
                        Icons.person,
                        Colors.green,
                      ),
                      const SizedBox(width: 10),
                      summaryCard(
                        "Absent",
                        "$absent",
                        Icons.person_off,
                        Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView.builder(
                      itemCount: students.length,
                      itemBuilder: (context, index) {
                        return studentCard(students[index]);
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
