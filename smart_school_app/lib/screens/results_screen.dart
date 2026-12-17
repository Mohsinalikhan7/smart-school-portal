import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ResultsScreen extends StatefulWidget {
  final String role;
  final int userId;

  const ResultsScreen({super.key, required this.role, required this.userId});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List students = [];
  Map<String, dynamic>? selectedStudent;
  List results = [];
  List assignedSubjects = [];

  bool isLoading = false;
  String message = '';

  bool get isTeacher => widget.role.toLowerCase() == 'teacher';
  bool get isStudent => widget.role.toLowerCase() == 'student';
  bool get isAdmin => widget.role.toLowerCase() == 'admin';

  @override
  void initState() {
    super.initState();

    if (isStudent) {
      fetchResults();
    }

    // Teacher
    if (isTeacher) {
      fetchAssignedSubjects();
      fetchStudents();
    }

    // Admin
    if (isAdmin) {
      fetchAllStudents();
    }
  }

  Future<void> fetchStudents() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/results/teacher/${widget.userId}/students',
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          students = jsonDecode(response.body);
        });
      }
    } catch (e) {
      debugPrint("Students error: $e");
    }
  }

  Future<void> fetchAllStudents() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/students'),
      );

      if (response.statusCode == 200) {
        setState(() {
          students = jsonDecode(response.body);
        });
      }
    } catch (e) {
      debugPrint("Admin students error: $e");
    }
  }

  Future<void> fetchAssignedSubjects() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/teacher-subject-classes/${widget.userId}',
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          assignedSubjects = jsonDecode(response.body);
        });
      }
    } catch (e) {
      debugPrint("Assigned subjects error: $e");
    }
  }

  Future<void> fetchResults() async {
    final studentId = isStudent
        ? widget.userId.toString()
        : selectedStudent?['id']?.toString() ?? '';

    if (studentId.isEmpty) {
      setState(() => message = "Select student first");
      return;
    }

    setState(() {
      isLoading = true;
      message = '';
    });

    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/results/student/$studentId'),
      );

      if (response.statusCode == 200) {
        setState(() {
          results = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          results = [];
          message = "Failed to load results";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        message = "Failed to load results";
        isLoading = false;
      });
    }
  }

  void showBulkResultDialog() {
    String? selectedAssignmentId;
    String? selectedExamType;
    List classStudents = [];
    Map<int, TextEditingController> marksControllers = {};
    bool dialogLoading = false;
    String dialogMessage = '';

    Future<void> loadStudentsForSelectedClass(
      StateSetter setDialogState,
      String assignmentId,
    ) async {
      final assignment = assignedSubjects.firstWhere(
        (item) => item['id'].toString() == assignmentId,
        orElse: () => null,
      );

      if (assignment == null) return;

      final selectedClassId = assignment['class_id'];

      setDialogState(() {
        dialogLoading = true;
        dialogMessage = '';
        classStudents = [];
        marksControllers.clear();
      });

      try {
        final filtered = students.where((student) {
          return student['class_id'].toString() == selectedClassId.toString();
        }).toList();

        for (var student in filtered) {
          marksControllers[student['id']] = TextEditingController();
        }

        setDialogState(() {
          classStudents = filtered;
          dialogLoading = false;
        });
      } catch (e) {
        setDialogState(() {
          dialogMessage = "Failed to load class students";
          dialogLoading = false;
        });
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                "Add Class Results",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 650,
                height: 560,
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedAssignmentId,
                      decoration: const InputDecoration(
                        labelText: "Select Subject & Class",
                        prefixIcon: Icon(Icons.menu_book),
                        border: OutlineInputBorder(),
                      ),
                      items: assignedSubjects.map<DropdownMenuItem<String>>((
                        item,
                      ) {
                        return DropdownMenuItem<String>(
                          value: item['id'].toString(),
                          child: Text(
                            "${item['subject_name']} (${item['class_name']})",
                          ),
                        );
                      }).toList(),
                      onChanged: (value) async {
                        if (value == null) return;

                        setDialogState(() {
                          selectedAssignmentId = value;
                        });

                        await loadStudentsForSelectedClass(
                          setDialogState,
                          value,
                        );
                      },
                    ),

                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      value: selectedExamType,
                      decoration: const InputDecoration(
                        labelText: "Select Exam Type",
                        prefixIcon: Icon(Icons.assignment),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'first_term',
                          child: Text('First Term'),
                        ),
                        DropdownMenuItem(
                          value: 'second_term',
                          child: Text('Second Term'),
                        ),
                        DropdownMenuItem(
                          value: 'final_exam',
                          child: Text('Final Exam'),
                        ),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedExamType = value;
                        });
                      },
                    ),

                    const SizedBox(height: 14),

                    if (dialogMessage.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          dialogMessage,
                          style: TextStyle(color: Colors.red.shade800),
                        ),
                      ),

                    Expanded(
                      child: dialogLoading
                          ? const Center(child: CircularProgressIndicator())
                          : classStudents.isEmpty
                          ? const Center(
                              child: Text(
                                "Select subject/class to load students",
                              ),
                            )
                          : ListView.builder(
                              itemCount: classStudents.length,
                              itemBuilder: (context, index) {
                                final student = classStudents[index];
                                final controller =
                                    marksControllers[student['id']]!;

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          child: Text("${index + 1}"),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                student['student_name']
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                "Roll No: ${student['roll_no']}",
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(
                                          width: 120,
                                          child: TextField(
                                            controller: controller,
                                            keyboardType: TextInputType.number,
                                            decoration: const InputDecoration(
                                              labelText: "Marks",
                                              border: OutlineInputBorder(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: const Text("Cancel"),
                  onPressed: () => Navigator.pop(context),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text("Save All"),
                  onPressed: () async {
                    if (selectedAssignmentId == null ||
                        selectedExamType == null ||
                        classStudents.isEmpty) {
                      setDialogState(() {
                        dialogMessage =
                            "Select subject/class, exam type, and enter marks";
                      });
                      return;
                    }

                    final resultList = <Map<String, dynamic>>[];

                    for (var student in classStudents) {
                      final text =
                          marksControllers[student['id']]?.text.trim() ?? '';

                      if (text.isEmpty) continue;

                      final marks = int.tryParse(text);

                      if (marks == null || marks < 0 || marks > 100) {
                        setDialogState(() {
                          dialogMessage =
                              "Invalid marks for ${student['student_name']}";
                        });
                        return;
                      }

                      resultList.add({
                        "student_id": student['id'],
                        "marks": marks,
                      });
                    }

                    if (resultList.isEmpty) {
                      setDialogState(() {
                        dialogMessage = "Enter marks for at least one student";
                      });
                      return;
                    }

                    try {
                      final response = await http.post(
                        Uri.parse('http://127.0.0.1:5000/api/results/bulk'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({
                          "teacher_id": widget.userId,
                          "teacher_subject_class_id": int.parse(
                            selectedAssignmentId!,
                          ),
                          "exam_type": selectedExamType,
                          "results": resultList,
                        }),
                      );

                      final data = jsonDecode(response.body);

                      if (response.statusCode == 200 ||
                          response.statusCode == 201) {
                        if (mounted) Navigator.pop(context);

                        setState(() {
                          message =
                              data['message'] ?? "Results saved successfully";
                        });

                        if (selectedStudent != null || isStudent) {
                          await fetchResults();
                        }
                      } else {
                        setDialogState(() {
                          dialogMessage =
                              data['message'] ?? "Failed to save results";
                        });
                      }
                    } catch (e) {
                      setDialogState(() {
                        dialogMessage = "Error saving results";
                      });
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  int safeInt(dynamic value) {
    if (value == null) return 0;
    return int.tryParse(value.toString()) ?? 0;
  }

  int calculateTotal(dynamic item) {
    return safeInt(item['first_term']) +
        safeInt(item['second_term']) +
        safeInt(item['final_exam']);
  }

  int paperCount(dynamic item) {
    int count = 0;
    if (item['first_term'] != null) count++;
    if (item['second_term'] != null) count++;
    if (item['final_exam'] != null) count++;
    return count;
  }

  double calculatePercentage(dynamic item) {
    final count = paperCount(item);
    if (count == 0) return 0;
    return (calculateTotal(item) / (count * 100)) * 100;
  }

  String calculateGrade(dynamic item) {
    final p = calculatePercentage(item);
    if (p >= 80) return 'A';
    if (p >= 70) return 'B';
    if (p >= 60) return 'C';
    if (p >= 50) return 'D';
    return 'F';
  }

  Color gradeColor(String grade) {
    if (grade == 'A') return Colors.green;
    if (grade == 'B') return Colors.blue;
    if (grade == 'C') return Colors.orange;
    return Colors.red;
  }

  Widget buildSearchBox() {
    if (isStudent) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Autocomplete<Map<String, dynamic>>(
              displayStringForOption: (student) {
                return "${student['student_name']} • Roll: ${student['roll_no']} • ${student['class_name'] ?? ''}";
              },
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return const Iterable<Map<String, dynamic>>.empty();
                }

                final query = textEditingValue.text.toLowerCase();

                return students.where((student) {
                  final name =
                      student['student_name']?.toString().toLowerCase() ?? '';
                  final roll =
                      student['roll_no']?.toString().toLowerCase() ?? '';
                  final className =
                      student['class_name']?.toString().toLowerCase() ?? '';

                  return name.contains(query) ||
                      roll.contains(query) ||
                      className.contains(query);
                }).cast<Map<String, dynamic>>();
              },
              onSelected: (student) async {
                setState(() {
                  selectedStudent = student;
                  results = [];
                  message = '';
                });

                await fetchResults();
              },
              fieldViewBuilder:
                  (
                    context,
                    textEditingController,
                    focusNode,
                    onFieldSubmitted,
                  ) {
                    return TextField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        labelText:
                            "Search assigned student by name, roll, or class",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    );
                  },
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: fetchResults,
            icon: const Icon(Icons.analytics),
            label: const Text("Load"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSummaryCard() {
    if (results.isEmpty) return const SizedBox();

    double avg = 0;
    for (var r in results) {
      avg += calculatePercentage(r);
    }
    avg = avg / results.length;

    String overallGrade;
    if (avg >= 80) {
      overallGrade = 'A';
    } else if (avg >= 70) {
      overallGrade = 'B';
    } else if (avg >= 60) {
      overallGrade = 'C';
    } else if (avg >= 50) {
      overallGrade = 'D';
    } else {
      overallGrade = 'F';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.deepPurple.shade500],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white24,
            child: Icon(Icons.school, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Academic Summary",
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Text(
                  "${results.length} Subjects",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                "${avg.toStringAsFixed(1)}%",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
              Text(
                "Grade $overallGrade",
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildStudentInfo() {
    if (selectedStudent == null || isStudent) {
      return const SizedBox();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(radius: 28, child: Icon(Icons.person)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedStudent!['student_name'].toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text("Roll No: ${selectedStudent!['roll_no']}"),
                Text("Class: ${selectedStudent!['class_name'] ?? ''}"),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget marksBox(String title, dynamic value) {
    final text = value == null ? "Not added" : value.toString();

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 5),
            Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  Widget resultCard(dynamic r) {
    final total = calculateTotal(r);
    final percentage = calculatePercentage(r);
    final grade = calculateGrade(r);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: gradeColor(grade).withOpacity(0.15),
                child: Icon(Icons.menu_book, color: gradeColor(grade)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  r['subject'].toString(),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: gradeColor(grade).withOpacity(0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  "Grade $grade",
                  style: TextStyle(
                    color: gradeColor(grade),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              marksBox("First Term", r['first_term']),
              marksBox("Second Term", r['second_term']),
              marksBox("Final Exam", r['final_exam']),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  "Total: $total",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                "${percentage.toStringAsFixed(2)}%",
                style: TextStyle(
                  color: gradeColor(grade),
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool canAddResult = isTeacher;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text(isStudent ? "My Results" : "Results Management"),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: "Refresh",
            icon: const Icon(Icons.refresh),
            onPressed: fetchResults,
          ),
          if (canAddResult)
            IconButton(
              tooltip: "Add Class Results",
              icon: const Icon(Icons.add),
              onPressed: showBulkResultDialog,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // SEARCH BOX
            buildSearchBox(),

            // STUDENT INFO CARD
            buildStudentInfo(),

            // SUMMARY CARD
            buildSummaryCard(),

            // MESSAGE BOX
            if (message.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  message,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),

            // RESULTS LIST
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : results.isEmpty
                  ? Center(
                      child: Text(
                        selectedStudent == null && !isStudent
                            ? "Search and select a student"
                            : "No results found",
                        style: const TextStyle(fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        return resultCard(results[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
