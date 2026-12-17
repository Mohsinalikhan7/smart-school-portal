import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});

  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  List teachers = [];
  List classes = [];
  List subjects = [];

  bool isLoading = true;
  String message = '';

  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    fetchTeachers();
    fetchClasses();
    fetchSubjects();
  }

  Future<void> fetchSubjects() async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:5000/api/subjects'),
    );

    if (!mounted) return;
    setState(() {
      subjects = jsonDecode(response.body);
    });
  }

  Future<void> fetchTeachers() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/teachers'),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        teachers = data;
        isLoading = false;
        message = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        message = 'Failed to load teachers';
        isLoading = false;
      });
    }
  }

  Future<void> assignTeachingClass({
    required int teacherId,
    required int classId,
    required int subjectId,
  }) async {
    final response = await http.post(
      Uri.parse('http://127.0.0.1:5000/api/teacher-subject-classes'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "teacher_id": teacherId,
        "class_id": classId,
        "subject_id": subjectId,
      }),
    );

    final data = jsonDecode(response.body);

    setState(() {
      message = data['message'] ?? 'Teaching class assigned';
    });
  }

  Future<void> fetchClasses() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/classes'),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;
      setState(() {
        classes = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        message = 'Failed to load classes';
      });
    }
  }

  Future<void> assignClassToTeacher({
    required int teacherId,
    required int classId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/teacher-classes'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"teacher_id": teacherId, "class_id": classId}),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      // SUCCESS
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(data['message'] ?? 'Class assigned successfully'),
          ),
        );

        await fetchTeachers();
      } else {
        // BACKEND VALIDATION ERRORS
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text(data['message'] ?? 'Assignment failed'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Server error: $e'),
        ),
      );
    }
  }

  void showAssignTeachingDialog(dynamic teacher) {
    int? selectedClassId;
    int? selectedSubjectId;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                "Assign Teaching to ${safeText(teacher['teacher_name'])}",
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  /// SUBJECT DROPDOWN
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: "Select Subject",
                      border: OutlineInputBorder(),
                    ),
                    items: subjects.map<DropdownMenuItem<int>>((s) {
                      return DropdownMenuItem<int>(
                        value: s['id'],
                        child: Text(s['subject_name']),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedSubjectId = value;
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  /// CLASS DROPDOWN
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: "Select Class",
                      border: OutlineInputBorder(),
                    ),
                    items: classes.map<DropdownMenuItem<int>>((c) {
                      return DropdownMenuItem<int>(
                        value: c['id'],
                        child: Text(c['class_name']),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedClassId = value;
                      });
                    },
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Cancel"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    if (selectedClassId == null || selectedSubjectId == null) {
                      setState(() {
                        message = "Select subject and class";
                      });
                      return;
                    }

                    await assignTeachingClass(
                      teacherId: teacher['id'],
                      classId: selectedClassId!,
                      subjectId: selectedSubjectId!,
                    );

                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);
                  },
                  child: const Text("Assign"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void showAssignClassDialog(dynamic teacher) {
    int? selectedClassId;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text("Assign Class to ${safeText(teacher['teacher_name'])}"),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return classes.isEmpty
                  ? const Text('No classes found. Please add classes first.')
                  : DropdownButtonFormField<int>(
                      initialValue: selectedClassId,
                      decoration: const InputDecoration(
                        labelText: "Select Class",
                        border: OutlineInputBorder(),
                      ),
                      items: classes.map<DropdownMenuItem<int>>((classItem) {
                        return DropdownMenuItem<int>(
                          value: classItem['id'],
                          child: Text(classItem['class_name'].toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedClassId = value;
                        });
                      },
                    );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: classes.isEmpty
                  ? null
                  : () async {
                      if (selectedClassId == null) {
                        setState(() {
                          message = 'Please select a class';
                        });
                        return;
                      }

                      await assignClassToTeacher(
                        teacherId: teacher['id'],
                        classId: selectedClassId!,
                      );

                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);
                    },
              child: const Text("Assign"),
            ),
          ],
        );
      },
    );
  }

  Future<void> deactivateTeacher(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('http://127.0.0.1:5000/api/teachers/$id'),
      );

      if (response.statusCode == 200) {
        await fetchTeachers();
        if (!mounted) return;
        setState(() {
          message = 'Teacher removed successfully';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        message = 'Error deleting teacher';
      });
    }
  }

  void confirmDelete(dynamic teacher) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Teacher'),
          content: Text(
            'Are you sure you want to delete ${safeText(teacher['teacher_name'])}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await deactivateTeacher(teacher['id']);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  String safeText(dynamic value) {
    if (value == null || value.toString().isEmpty) return 'N/A';
    return value.toString();
  }

  Widget assignedClassBadge(dynamic value) {
    final assignedClass = safeText(value);
    final isAssigned =
        assignedClass != 'N/A' && assignedClass != 'Not Assigned';

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isAssigned ? Colors.green : Colors.orange,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAssigned ? 'Assigned: $assignedClass' : 'Not Assigned',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void showAddTeacherDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final subjectController = TextEditingController();
    final phoneController = TextEditingController();
    final passwordController = TextEditingController();

    String? gender;
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Add Teacher"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: "Name"),
                    ),

                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: "Email"),
                    ),

                    TextField(
                      controller: subjectController,
                      decoration: const InputDecoration(labelText: "Subject"),
                    ),

                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: "Phone"),
                    ),

                    /// PASSWORD FIELD
                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                        labelText: "Password *",
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),

                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: "Gender"),
                      items: const [
                        DropdownMenuItem(value: "male", child: Text("Male")),
                        DropdownMenuItem(
                          value: "female",
                          child: Text("Female"),
                        ),
                      ],
                      onChanged: (value) {
                        gender = value;
                      },
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    if (passwordController.text.trim().length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Password must be at least 6 characters",
                          ),
                        ),
                      );
                      return;
                    }

                    await addTeacher(
                      nameController.text.trim(),
                      emailController.text.trim(),
                      subjectController.text.trim(),
                      phoneController.text.trim(),
                      gender ?? "male",
                      passwordController.text.trim(),
                    );

                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text("Add"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> addTeacher(
    String name,
    String email,
    String subject,
    String phone,
    String gender,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/teachers'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "teacher_name": name,
          "email": email,
          "password": password,
          "subject": subject,
          "phone": phone,
          "gender": gender,
        }),
      );

      if (response.statusCode == 201) {
        fetchTeachers();
      } else {
        setState(() {
          message = "Failed to add teacher";
        });
      }
    } catch (e) {
      setState(() {
        message = "Error adding teacher";
      });
    }
  }

  Future<List> fetchTeachingAssignments(int teacherId) async {
    final response = await http.get(
      Uri.parse('http://127.0.0.1:5000/api/teacher-subject-classes/$teacherId'),
    );

    return jsonDecode(response.body);
  }

  Future<void> deleteTeachingAssignment(int id) async {
    final response = await http.delete(
      Uri.parse('http://127.0.0.1:5000/api/teacher-subject-classes/$id'),
    );

    if (response.statusCode == 200) {
      setState(() {
        message = 'Teaching assignment removed';
      });
    }
  }

  void showTeachingAssignmentsDialog(dynamic teacher) async {
    final assignments = await fetchTeachingAssignments(teacher['id']);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            "Teaching Assignments\n${safeText(teacher['teacher_name'])}",
          ),
          content: assignments.isEmpty
              ? const Text("No teaching assignments found")
              : SizedBox(
                  width: 420,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: assignments.length,
                    itemBuilder: (context, index) {
                      final item = assignments[index];

                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.menu_book,
                            color: Colors.blue,
                          ),
                          title: Text(
                            safeText(item['subject_name']).toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            "Class: ${safeText(item['class_name'])}",
                          ),
                          trailing: IconButton(
                            tooltip: "Delete Assignment",
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: dialogContext,
                                builder: (confirmContext) {
                                  return AlertDialog(
                                    title: const Text("Delete Assignment"),
                                    content: const Text(
                                      "Are you sure you want to delete this assignment?",
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(
                                          confirmContext,
                                          false,
                                        ),
                                        child: const Text("Cancel"),
                                      ),

                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(confirmContext, true),
                                        child: const Text("Delete"),
                                      ),
                                    ],
                                  );
                                },
                              );

                              if (confirm != true) return;

                              await deleteTeachingAssignment(item['id']);

                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);

                              showTeachingAssignmentsDialog(teacher);
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredTeachers = teachers.where((teacher) {
      final query = searchQuery.toLowerCase();
      final name = teacher['teacher_name']?.toString().toLowerCase() ?? '';
      final email = teacher['email']?.toString().toLowerCase() ?? '';
      final subject = teacher['subject']?.toString().toLowerCase() ?? '';
      final phone = teacher['phone']?.toString().toLowerCase() ?? '';
      final assignedClass =
          teacher['assigned_class']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          email.contains(query) ||
          subject.contains(query) ||
          phone.contains(query) ||
          assignedClass.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Teachers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              fetchTeachers();
              fetchClasses();
            },
          ),
        ],
      ),

      // ✅ CORRECT PLACE
      floatingActionButton: FloatingActionButton(
        onPressed: showAddTeacherDialog,
        child: const Icon(Icons.add),
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : message.isNotEmpty && teachers.isEmpty
          ? Center(child: Text(message))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      labelText:
                          'Search by name, email, subject, phone, or class',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        searchQuery = value;
                      });
                    },
                  ),
                ),
                if (message.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(message),
                  ),
                Expanded(
                  child: filteredTeachers.isEmpty
                      ? const Center(child: Text('No teachers found'))
                      : ListView.builder(
                          itemCount: filteredTeachers.length,
                          itemBuilder: (context, index) {
                            final teacher = filteredTeachers[index];

                            return Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 7,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: CircleAvatar(
                                  radius: 26,
                                  backgroundColor: Colors.blue.withOpacity(
                                    0.12,
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    color: Colors.blue,
                                  ),
                                ),
                                title: Text(
                                  safeText(teacher['teacher_name']),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Email: ${safeText(teacher['email'])}",
                                      ),
                                      Text(
                                        "Subject: ${safeText(teacher['subject'])}",
                                      ),
                                      Text(
                                        "Phone: ${safeText(teacher['phone'])}",
                                      ),
                                      assignedClassBadge(
                                        teacher['assigned_class'],
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert),
                                  onSelected: (value) {
                                    if (value == "assign_class") {
                                      showAssignClassDialog(teacher);
                                    } else if (value == "assign_teaching") {
                                      showAssignTeachingDialog(teacher);
                                    } else if (value == "view_assignments") {
                                      showTeachingAssignmentsDialog(teacher);
                                    } else if (value == "delete") {
                                      confirmDelete(teacher);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: "assign_class",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.class_,
                                            color: Colors.purple,
                                          ),
                                          SizedBox(width: 10),
                                          Text("Assign Class"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "assign_teaching",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.menu_book,
                                            color: Colors.blue,
                                          ),
                                          SizedBox(width: 10),
                                          Text("Assign Subject & Class"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "view_assignments",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.visibility,
                                            color: Colors.green,
                                          ),
                                          SizedBox(width: 10),
                                          Text("View Assignments"),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: "delete",
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          SizedBox(width: 10),
                                          Text("Delete Teacher"),
                                        ],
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
    );
  }
}
