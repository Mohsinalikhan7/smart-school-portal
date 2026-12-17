import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List students = [];
  List classes = [];

  bool isLoading = true;
  String message = '';

  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    fetchStudents();
    fetchClasses();
  }

  String safeText(dynamic value) {
    if (value == null || value.toString().isEmpty) return 'N/A';
    return value.toString();
  }

  Future<void> fetchStudents() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/students'),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        students = data;
        isLoading = false;
        message = '';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Failed to load students';
        isLoading = false;
      });
    }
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

  Future<void> addStudent({
    required String name,
    required String gender,
    required String dob,
    required String roll,
    required String phone,
    required String address,
    required String admissionDate,
    required int classId,
    required String guardian,
    required String guardianPhone,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/students'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "student_name": name,
          "gender": gender,
          "date_of_birth": dob.isEmpty ? null : dob,
          "roll_no": roll,
          "phone": phone.isEmpty ? null : phone,
          "address": address.isEmpty ? null : address,
          "admission_date": admissionDate.isEmpty ? null : admissionDate,
          "class_id": classId,
          "guardian_name": guardian.isEmpty ? null : guardian,
          "guardian_phone": guardianPhone.isEmpty ? null : guardianPhone,
          "email": email,
          "password": password,
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 201) {
        await fetchStudents();
        setState(() {
          message = data['message'] ?? 'Student added successfully';
        });
      } else {
        setState(() {
          message = data['message'] ?? 'Failed to add student';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error adding student';
      });
    }
  }

  Future<void> updateStudent({
    required int id,
    required String name,
    required String gender,
    required String dob,
    required String roll,
    required String phone,
    required String address,
    required String admissionDate,
    required int classId,
    required String guardian,
    required String guardianPhone,
    required String email,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('http://127.0.0.1:5000/api/students/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "student_name": name,
          "gender": gender,
          "date_of_birth": dob.isEmpty ? null : dob,
          "roll_no": roll,
          "phone": phone.isEmpty ? null : phone,
          "address": address.isEmpty ? null : address,
          "admission_date": admissionDate.isEmpty ? null : admissionDate,
          "class_id": classId,
          "guardian_name": guardian.isEmpty ? null : guardian,
          "guardian_phone": guardianPhone.isEmpty ? null : guardianPhone,
          "email": email,
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 200) {
        await fetchStudents();
        setState(() {
          message = data['message'] ?? 'Student updated successfully';
        });
      } else {
        setState(() {
          message = data['message'] ?? 'Failed to update student';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error updating student';
      });
    }
  }

  Future<void> deactivateStudent(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('http://127.0.0.1:5000/api/students/$id'),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        await fetchStudents();
        setState(() {
          message = 'Student removed successfully';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        message = 'Error deleting student';
      });
    }
  }

  void showAddStudentDialog() {
    final nameController = TextEditingController();
    final dobController = TextEditingController();
    final rollController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final admissionDateController = TextEditingController();
    final guardianController = TextEditingController();
    final guardianPhoneController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();

    int? selectedClassId;
    String? selectedGender;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Student'),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Student Name *',
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGender,
                      decoration: const InputDecoration(labelText: 'Gender *'),
                      items: const [
                        DropdownMenuItem(value: 'male', child: Text('Male')),
                        DropdownMenuItem(
                          value: 'female',
                          child: Text('Female'),
                        ),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                    TextField(
                      controller: dobController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime(2008),
                          firstDate: DateTime(1990),
                          lastDate: DateTime.now(),
                        );

                        if (pickedDate != null) {
                          dobController.text = DateFormat(
                            'yyyy-MM-dd',
                          ).format(pickedDate);
                        }
                      },
                    ),
                    TextField(
                      controller: rollController,
                      decoration: const InputDecoration(labelText: 'Roll No *'),
                    ),
                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    TextField(
                      controller: addressController,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                    TextField(
                      controller: admissionDateController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Admission Date',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );

                        if (pickedDate != null) {
                          admissionDateController.text = DateFormat(
                            'yyyy-MM-dd',
                          ).format(pickedDate);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: selectedClassId,
                      decoration: const InputDecoration(
                        labelText: 'Select Class *',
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
                    ),
                    TextField(
                      controller: guardianController,
                      decoration: const InputDecoration(
                        labelText: 'Guardian Name',
                      ),
                    ),
                    TextField(
                      controller: guardianPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'Guardian Phone',
                      ),
                    ),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email *'),
                    ),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password *',
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty ||
                    rollController.text.trim().isEmpty ||
                    emailController.text.trim().isEmpty ||
                    passwordController.text.trim().isEmpty ||
                    selectedGender == null ||
                    selectedClassId == null) {
                  setState(() {
                    message =
                        'Name, gender, roll no, class, email and password are required';
                  });
                  return;
                }

                await addStudent(
                  name: nameController.text.trim(),
                  gender: selectedGender!,
                  dob: dobController.text.trim(),
                  roll: rollController.text.trim(),
                  phone: phoneController.text.trim(),
                  address: addressController.text.trim(),
                  admissionDate: admissionDateController.text.trim(),
                  classId: selectedClassId!,
                  guardian: guardianController.text.trim(),
                  guardianPhone: guardianPhoneController.text.trim(),
                  email: emailController.text.trim(),
                  password: passwordController.text.trim(),
                );

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void showEditStudentDialog(dynamic student) {
    final nameController = TextEditingController(
      text: student['student_name'] ?? '',
    );
    final dobController = TextEditingController(
      text: student['date_of_birth']?.toString().split('T').first ?? '',
    );
    final rollController = TextEditingController(
      text: student['roll_no'] ?? '',
    );
    final phoneController = TextEditingController(text: student['phone'] ?? '');
    final addressController = TextEditingController(
      text: student['address'] ?? '',
    );
    final admissionDateController = TextEditingController(
      text: student['admission_date']?.toString().split('T').first ?? '',
    );
    final guardianController = TextEditingController(
      text: student['guardian_name'] ?? '',
    );
    final guardianPhoneController = TextEditingController(
      text: student['guardian_phone'] ?? '',
    );
    final emailController = TextEditingController(text: student['email'] ?? '');

    String? selectedGender = student['gender'];
    int? selectedClassId = student['class_id'];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Student'),
          content: StatefulBuilder(
            builder: (context, setDialogState) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Student Name *',
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGender,
                      decoration: const InputDecoration(labelText: 'Gender *'),
                      items: const [
                        DropdownMenuItem(value: 'male', child: Text('Male')),
                        DropdownMenuItem(
                          value: 'female',
                          child: Text('Female'),
                        ),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedGender = value;
                        });
                      },
                    ),
                    TextField(
                      controller: dobController,
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth YYYY-MM-DD',
                      ),
                    ),
                    TextField(
                      controller: rollController,
                      decoration: const InputDecoration(labelText: 'Roll No *'),
                    ),
                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    TextField(
                      controller: addressController,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                    TextField(
                      controller: admissionDateController,
                      decoration: const InputDecoration(
                        labelText: 'Admission Date YYYY-MM-DD',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: selectedClassId,
                      decoration: const InputDecoration(
                        labelText: 'Select Class *',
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
                    ),
                    TextField(
                      controller: guardianController,
                      decoration: const InputDecoration(
                        labelText: 'Guardian Name',
                      ),
                    ),
                    TextField(
                      controller: guardianPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'Guardian Phone',
                      ),
                    ),
                    TextField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedGender == null || selectedClassId == null) {
                  setState(() {
                    message = 'Gender and class are required';
                  });
                  return;
                }

                await updateStudent(
                  id: student['id'],
                  name: nameController.text.trim(),
                  gender: selectedGender!,
                  dob: dobController.text.trim(),
                  roll: rollController.text.trim(),
                  phone: phoneController.text.trim(),
                  address: addressController.text.trim(),
                  admissionDate: admissionDateController.text.trim(),
                  classId: selectedClassId!,
                  guardian: guardianController.text.trim(),
                  guardianPhone: guardianPhoneController.text.trim(),
                  email: emailController.text.trim(),
                );

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  void showStudentDetails(dynamic student) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(safeText(student['student_name'])),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Roll No: ${safeText(student['roll_no'])}'),
                Text('Class: ${safeText(student['class_name'])}'),
                Text('Gender: ${safeText(student['gender'])}'),
                Text('Phone: ${safeText(student['phone'])}'),
                Text('Address: ${safeText(student['address'])}'),
                Text('Guardian: ${safeText(student['guardian_name'])}'),
                Text('Guardian Phone: ${safeText(student['guardian_phone'])}'),
                Text('Email: ${safeText(student['email'])}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void confirmDelete(dynamic student) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Student'),
          content: Text(
            'Are you sure you want to delete ${safeText(student['student_name'])}?',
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
                await deactivateStudent(student['id']);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredStudents = students.where((student) {
      final query = searchQuery.toLowerCase();
      final name = student['student_name']?.toString().toLowerCase() ?? '';
      final roll = student['roll_no']?.toString().toLowerCase() ?? '';
      final email = student['email']?.toString().toLowerCase() ?? '';
      final phone = student['phone']?.toString().toLowerCase() ?? '';
      final className = student['class_name']?.toString().toLowerCase() ?? '';

      return name.contains(query) ||
          roll.contains(query) ||
          email.contains(query) ||
          phone.contains(query) ||
          className.contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              fetchStudents();
              fetchClasses();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddStudentDialog,
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      labelText:
                          'Search by name, roll no, email, phone, or class',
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
                  child: filteredStudents.isEmpty
                      ? const Center(child: Text('No students found'))
                      : ListView.builder(
                          itemCount: filteredStudents.length,
                          itemBuilder: (context, index) {
                            final student = filteredStudents[index];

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
                                  safeText(student['student_name']),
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
                                        'Roll: ${safeText(student['roll_no'])}',
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.withOpacity(0.10),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: Text(
                                          safeText(student['class_name']),
                                          style: const TextStyle(
                                            color: Colors.blue,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Email: ${safeText(student['email'])}',
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert),
                                  onSelected: (value) {
                                    if (value == 'view') {
                                      showStudentDetails(student);
                                    } else if (value == 'edit') {
                                      showEditStudentDialog(student);
                                    } else if (value == 'delete') {
                                      confirmDelete(student);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'view',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.visibility,
                                            color: Colors.green,
                                          ),
                                          SizedBox(width: 10),
                                          Text('View Details'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit, color: Colors.blue),
                                          SizedBox(width: 10),
                                          Text('Edit Student'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          SizedBox(width: 10),
                                          Text('Delete Student'),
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
