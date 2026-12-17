import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'fees_screen.dart';
import 'view_attendance_screen.dart';
import 'login_screen.dart';
import 'students_screen.dart';
import 'teachers_screen.dart';
import 'attendance_screen.dart';
import 'pending_payments_screen.dart';
import 'notifications_screen.dart';
import 'results_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String userName;
  final String role;
  final int userId;

  const DashboardScreen({
    super.key,
    required this.userName,
    required this.role,
    required this.userId,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List assignments = [];
  Map analytics = {};

  String? profileImage;
  final ImagePicker picker = ImagePicker();
  int notificationCount = 0;

  @override
  void initState() {
    super.initState();
    fetchNotificationCount();

    final role = widget.role.toLowerCase();

    if (role == "student") {
      fetchStudentProfile();
    }

    if (role == "teacher") {
      fetchAssignments();
      fetchTeacherProfile();
    }

    if (role == "admin") {
      fetchAnalytics();
    }
  }

  Future<void> fetchStudentProfile() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/students'),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);

        for (final item in data) {
          if (item['id'].toString() == widget.userId.toString()) {
            if (!mounted) return;
            setState(() {
              profileImage = item['profile_image'];
            });
            break;
          }
        }
      }
    } catch (e) {
      debugPrint("Student profile fetch error: $e");
    }
  }

  Future<void> fetchTeacherProfile() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/teachers'),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);

        for (final item in data) {
          if (item['id'].toString() == widget.userId.toString()) {
            if (!mounted) return;
            setState(() {
              profileImage = item['profile_image'];
            });
            break;
          }
        }
      }
    } catch (e) {
      debugPrint("Teacher profile fetch error: $e");
    }
  }

  Future<void> uploadStudentPhoto() async {
    await uploadProfilePhoto(
      endpoint:
          'http://127.0.0.1:5000/api/students/${widget.userId}/upload-image',
      responseKey: 'student',
      successMessage: 'Student profile photo uploaded',
    );
  }

  Future<void> uploadTeacherPhoto() async {
    await uploadProfilePhoto(
      endpoint:
          'http://127.0.0.1:5000/api/teachers/${widget.userId}/upload-image',
      responseKey: 'teacher',
      successMessage: 'Teacher profile photo uploaded',
    );
  }

  Future<void> uploadProfilePhoto({
    required String endpoint,
    required String responseKey,
    required String successMessage,
  }) async {
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
      );

      if (image == null) return;

      Uint8List bytes = await image.readAsBytes();

      final request = http.MultipartRequest('POST', Uri.parse(endpoint));

      request.files.add(
        http.MultipartFile.fromBytes(
          'profile_image',
          bytes,
          filename: image.name,
        ),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      final data = jsonDecode(responseBody);

      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          profileImage = data[responseKey]['profile_image'];
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green,
            content: Text(data['message'] ?? successMessage),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text(data['message'] ?? 'Upload failed'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text("Upload error: $e"),
        ),
      );
    }
  }

  Future<void> fetchAssignments() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/teacher-subject-classes/${widget.userId}',
        ),
      );

      if (!mounted) return;

      setState(() {
        assignments = jsonDecode(response.body);
      });
    } catch (e) {
      debugPrint("Error fetching assignments: $e");
    }
  }

  Future<void> fetchAnalytics() async {
    try {
      final response = await http.get(
        Uri.parse('http://127.0.0.1:5000/api/dashboard/analytics'),
      );

      if (!mounted) return;

      setState(() {
        analytics = jsonDecode(response.body);
      });
    } catch (e) {
      debugPrint("Error fetching analytics: $e");
    }
  }

  Future<void> fetchNotificationCount() async {
    try {
      final response = await http.get(
        Uri.parse(
          'http://127.0.0.1:5000/api/notifications/count?role=${widget.role.toLowerCase()}',
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        setState(() {
          notificationCount = data['count'] ?? 0;
        });
      }
    } catch (e) {
      debugPrint("Notification count error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final String safeRole = widget.role.isNotEmpty
        ? widget.role.toLowerCase()
        : 'unknown';

    final bool isAdmin = safeRole == 'admin';
    final bool isStudent = safeRole == 'student';
    final bool isTeacher = safeRole == 'teacher';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: const Text(
          'Smart School Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          Stack(
            children: [
              IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_none_rounded, size: 30),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NotificationsScreen(role: safeRole),
                    ),
                  );

                  if (!mounted) return;

                  setState(() {
                    notificationCount = 0;
                  });
                },
              ),

              if (notificationCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      notificationCount > 99 ? '99+' : '$notificationCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            buildHeaderCard(isTeacher, isStudent),
            const SizedBox(height: 14),
            if (isAdmin) buildAnalyticsSection(),
            Row(
              children: [
                const Text(
                  "Dashboard Modules",
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (isTeacher)
                  Text(
                    "${assignments.length} assigned",
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 3.15,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  if (isAdmin)
                    buildModuleCard(
                      title: 'Students',
                      subtitle: 'Manage records',
                      icon: Icons.school_rounded,
                      color: Colors.blue,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StudentsScreen(),
                          ),
                        );
                      },
                    ),
                  if (isAdmin)
                    buildModuleCard(
                      title: 'Teachers',
                      subtitle: 'Manage staff',
                      icon: Icons.groups_rounded,
                      color: Colors.deepPurple,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TeachersScreen(),
                          ),
                        );
                      },
                    ),
                  buildModuleCard(
                    title: 'Attendance',
                    subtitle: isTeacher
                        ? 'Take / view attendance'
                        : 'View records',
                    icon: Icons.check_circle_rounded,
                    color: Colors.green,
                    onTap: () {
                      if (isAdmin || isStudent) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ViewAttendanceScreen(
                              role: safeRole,
                              userId: widget.userId,
                            ),
                          ),
                        );
                      } else {
                        showAttendanceSheet(context, safeRole);
                      }
                    },
                  ),
                  if (isAdmin || isStudent)
                    buildModuleCard(
                      title: 'Fees',
                      subtitle: 'Payments & dues',
                      icon: Icons.payments_rounded,
                      color: Colors.orange,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FeesScreen(
                              role: safeRole,
                              userId: widget.userId,
                            ),
                          ),
                        );
                      },
                    ),
                  buildModuleCard(
                    title: 'Results',
                    subtitle: 'Academic performance',
                    icon: Icons.assignment_rounded,
                    color: Colors.indigo,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ResultsScreen(
                            role: safeRole,
                            userId: widget.userId,
                          ),
                        ),
                      );
                    },
                  ),
                  if (isAdmin)
                    buildModuleCard(
                      title: 'Pending Payments',
                      subtitle: 'Approve requests',
                      icon: Icons.pending_actions_rounded,
                      color: Colors.redAccent,
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PendingPaymentsScreen(),
                          ),
                        );

                        if (result == true) {
                          fetchAnalytics();
                        }
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildHeaderCard(bool isTeacher, bool isStudent) {
    final bool canUploadPhoto = isStudent || isTeacher;

    final String? imageUrl = profileImage != null
        ? 'http://127.0.0.1:5000$profileImage'
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.deepPurple.shade500],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                backgroundImage: imageUrl != null
                    ? NetworkImage(imageUrl)
                    : null,
                child: imageUrl == null
                    ? const Icon(Icons.person, color: Colors.blue, size: 36)
                    : null,
              ),
              if (canUploadPhoto)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: InkWell(
                    onTap: isStudent ? uploadStudentPhoto : uploadTeacherPhoto,
                    borderRadius: BorderRadius.circular(30),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.20),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome, ${widget.userName}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Role: ${widget.role.toUpperCase()}",
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (isTeacher) ...[
                  const SizedBox(height: 7),
                  Text(
                    "Assigned: ${assignments.length} subject/class",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: assignments.isEmpty
                        ? [buildAssignmentChip("No assignment yet")]
                        : assignments.map<Widget>((item) {
                            return buildAssignmentChip(
                              "${item['subject_name']} • ${item['class_name']}",
                            );
                          }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildAnalyticsSection() {
    return Column(
      children: [
        Row(
          children: [
            analyticsCard(
              "Students",
              "${analytics['total_students'] ?? 0}",
              Icons.school_rounded,
              Colors.blue,
            ),
            const SizedBox(width: 10),
            analyticsCard(
              "Teachers",
              "${analytics['total_teachers'] ?? 0}",
              Icons.groups_rounded,
              Colors.deepPurple,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            analyticsCard(
              "Pending",
              "${analytics['pending_payments'] ?? 0}",
              Icons.pending_actions_rounded,
              Colors.orange,
            ),
            const SizedBox(width: 10),
            analyticsCard(
              "This Month",
              "Rs. ${analytics['monthly_collection'] ?? 0}",
              Icons.payments_rounded,
              Colors.green,
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget analyticsCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "$title: $value",
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildAssignmentChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget buildModuleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showAttendanceSheet(BuildContext context, String safeRole) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit, color: Colors.green),
                title: const Text("Take Attendance"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AttendanceScreen(teacherId: widget.userId),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.visibility, color: Colors.blue),
                title: const Text("View Attendance"),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ViewAttendanceScreen(
                        role: safeRole,
                        userId: widget.userId,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
