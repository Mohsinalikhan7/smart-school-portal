import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ClassResultScreen extends StatefulWidget {
  final String role;
  final int userId;

  const ClassResultScreen({
    super.key,
    required this.role,
    required this.userId,
  });

  @override
  State<ClassResultScreen> createState() => _ClassResultScreenState();
}

class _ClassResultScreenState extends State<ClassResultScreen> {
  List classes = [];
  List results = [];

  int? selectedClassId;
  String? selectedSubject;

  bool isLoading = false;
  String message = '';

  List subjects = [];

  @override
  void initState() {
    super.initState();
    fetchClasses();
    fetchSubjects();
  }

  Future<void> fetchClasses() async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:5000/api/classes'),
    );

    setState(() {
      classes = jsonDecode(response.body);
    });
  }

  Future<void> fetchClassResults() async {
    if (selectedClassId == null || selectedSubject == null) {
      setState(() => message = 'Select class and subject');
      return;
    }

    setState(() {
      isLoading = true;
      message = '';
    });

    final response = await http.get(
      Uri.parse(
        'http://127.0.0.1:5000/api/results/class/$selectedClassId/subject/$selectedSubject',
      ),
    );

    setState(() {
      results = jsonDecode(response.body);
      isLoading = false;
    });
  }

  Future<void> fetchSubjects() async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:5000/api/subjects'),
    );

    setState(() {
      subjects = jsonDecode(response.body);
    });
  }

  int totalMarks(dynamic r) {
    return (r['first_term'] ?? 0) +
        (r['second_term'] ?? 0) +
        (r['final_exam'] ?? 0);
  }

  String grade(int total) {
    final percentage = (total / 300) * 100;

    if (percentage >= 80) return 'A';
    if (percentage >= 70) return 'B';
    if (percentage >= 60) return 'C';
    if (percentage >= 50) return 'D';
    return 'F';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Overall Class Result')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<int>(
              value: selectedClassId,
              decoration: const InputDecoration(labelText: 'Select Class'),
              items: classes.map<DropdownMenuItem<int>>((c) {
                return DropdownMenuItem<int>(
                  value: c['id'],
                  child: Text(c['class_name']),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => selectedClassId = value);
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: selectedSubject,
              decoration: const InputDecoration(labelText: 'Select Subject'),
              items: subjects.map<DropdownMenuItem<String>>((subject) {
                return DropdownMenuItem<String>(
                  value: subject['subject_name'],
                  child: Text(subject['subject_name'].toString().toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => selectedSubject = value);
              },
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: fetchClassResults,
              child: const Text('Load Class Result'),
            ),

            if (message.isNotEmpty) Text(message),

            const SizedBox(height: 16),

            if (isLoading) const CircularProgressIndicator(),

            Expanded(
              child: results.isEmpty && !isLoading
                  ? const Center(child: Text('No results found'))
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Roll No')),
                          DataColumn(label: Text('Student')),
                          DataColumn(label: Text('First')),
                          DataColumn(label: Text('Second')),
                          DataColumn(label: Text('Final')),
                          DataColumn(label: Text('Total')),
                          DataColumn(label: Text('Grade')),
                        ],
                        rows: results.map<DataRow>((r) {
                          final total = totalMarks(r);

                          return DataRow(
                            cells: [
                              DataCell(Text(r['roll_no']?.toString() ?? '-')),
                              DataCell(Text(r['student_name'] ?? '-')),
                              DataCell(
                                Text(r['first_term']?.toString() ?? '-'),
                              ),
                              DataCell(
                                Text(r['second_term']?.toString() ?? '-'),
                              ),
                              DataCell(
                                Text(r['final_exam']?.toString() ?? '-'),
                              ),
                              DataCell(Text(total.toString())),
                              DataCell(Text(grade(total))),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
