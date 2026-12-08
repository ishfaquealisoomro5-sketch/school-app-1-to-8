import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SchoolManagementApp());
}

class SchoolManagementApp extends StatelessWidget {
  const SchoolManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'School Manager (Class 1–8)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const SchoolDashboardScreen(),
    );
  }
}

class Student {
  final String id;
  final String name;
  final String fatherName;
  final String rollNo;
  final int classNumber; // 1 to 8
  final double monthlyFee;
  bool isPresent;
  bool isFeePaid;

  Student({
    required this.id,
    required this.name,
    required this.fatherName,
    required this.rollNo,
    required this.classNumber,
    required this.monthlyFee,
    this.isPresent = true,
    this.isFeePaid = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fatherName': fatherName,
        'rollNo': rollNo,
        'classNumber': classNumber,
        'monthlyFee': monthlyFee,
        'isPresent': isPresent,
        'isFeePaid': isFeePaid,
      };

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'],
        name: json['name'],
        fatherName: json['fatherName'] ?? '',
        rollNo: json['rollNo'],
        classNumber: json['classNumber'],
        monthlyFee: (json['monthlyFee'] as num).toDouble(),
        isPresent: json['isPresent'] ?? true,
        isFeePaid: json['isFeePaid'] ?? false,
      );
}

class SchoolDashboardScreen extends StatefulWidget {
  const SchoolDashboardScreen({super.key});

  @override
  State<SchoolDashboardScreen> createState() => _SchoolDashboardScreenState();
}

class _SchoolDashboardScreenState extends State<SchoolDashboardScreen> {
  int _selectedClass = 0; // 0 = All Classes, 1-8 = Specific Class
  List<Student> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedData = prefs.getString('students_data_v1');
    if (savedData != null) {
      final List<dynamic> decoded = jsonDecode(savedData);
      setState(() {
        _students = decoded.map((item) => Student.fromJson(item)).toList();
      });
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveStudents() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded =
        jsonEncode(_students.map((s) => s.toJson()).toList());
    await prefs.setString('students_data_v1', encoded);
  }

  List<Student> get _filteredStudents {
    if (_selectedClass == 0) return _students;
    return _students.where((s) => s.classNumber == _selectedClass).toList();
  }

  int get _presentCount =>
      _filteredStudents.where((s) => s.isPresent).length;

  int get _paidFeeCount =>
      _filteredStudents.where((s) => s.isFeePaid).length;

  void _openAddStudentSheet() {
    final nameController = TextEditingController();
    final fatherController = TextEditingController();
    final rollController = TextEditingController();
    final feeController = TextEditingController();
    int chosenClass = _selectedClass == 0 ? 1 : _selectedClass;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'New Student Admission',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Student Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: fatherController,
                      decoration: const InputDecoration(
                        labelText: 'Father Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: rollController,
                            decoration: const InputDecoration(
                              labelText: 'Roll No',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: chosenClass,
                            decoration: const InputDecoration(
                              labelText: 'Class (1–8)',
                              border: OutlineInputBorder(),
                            ),
                            items: List.generate(8, (index) {
                              final cls = index + 1;
                              return DropdownMenuItem(
                                value: cls,
                                child: Text('Class $cls'),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => chosenClass = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: feeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Monthly Fee (Rs.)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        if (nameController.text.trim().isEmpty ||
                            rollController.text.trim().isEmpty) {
                          return;
                        }
                        setState(() {
                          _students.add(
                            Student(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              name: nameController.text.trim(),
                              fatherName: fatherController.text.trim(),
                              rollNo: rollController.text.trim(),
                              classNumber: chosenClass,
                              monthlyFee:
                                  double.tryParse(feeController.text.trim()) ??
                                      0,
                            ),
                          );
                        });
                        _saveStudents();
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.save),
                      label: const Text('Save Student'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteStudent(Student student) {
    setState(() {
      _students.removeWhere((s) => s.id == student.id);
    });
    _saveStudents();
  }

  @override
  Widget build(BuildContext context) {
    final students = _filteredStudents;

    return Scaffold(
      appBar: AppBar(
        title: const Text('School Manager (Class 1–8)'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.indigo.shade50,
                  child: Row(
                    children: [
                      _buildStatCard(
                        'Total Students',
                        '${students.length}',
                        Icons.people,
                        Colors.indigo,
                      ),
                      const SizedBox(width: 8),
                      _buildStatCard(
                        'Present Today',
                        '$_presentCount / ${students.length}',
                        Icons.check_circle,
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildStatCard(
                        'Fee Paid',
                        '$_paidFeeCount / ${students.length}',
                        Icons.payments,
                        Colors.orange,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 54,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: 9,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedClass == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                              index == 0 ? 'All Classes' : 'Class $index'),
                          selected: isSelected,
                          onSelected: (_) {
                            setState(() => _selectedClass = index);
                          },
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: students.isEmpty
                      ? const Center(
                          child: Text(
                            'Abhi koi student add nahi hai.\nNeeche "Add Student" button daba kar record add karein.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 15),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: students.length,
                          itemBuilder: (context, index) {
                            final s = students[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${s.name} (Roll: ${s.rollNo})',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.indigo.shade100,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'Class ${s.classNumber}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: Colors.indigo,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline,
                                              color: Colors.red),
                                          onPressed: () => _deleteStudent(s),
                                        ),
                                      ],
                                    ),
                                    if (s.fatherName.isNotEmpty)
                                      Text(
                                        'Father: ${s.fatherName}',
                                        style: TextStyle(
                                            color: Colors.grey.shade700),
                                      ),
                                    const Divider(),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Text('Attendance: '),
                                            ActionChip(
                                              backgroundColor: s.isPresent
                                                  ? Colors.green.shade100
                                                  : Colors.red.shade100,
                                              label: Text(
                                                s.isPresent
                                                    ? 'Present'
                                                    : 'Absent',
                                                style: TextStyle(
                                                  color: s.isPresent
                                                      ? Colors.green.shade900
                                                      : Colors.red.shade900,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  s.isPresent = !s.isPresent;
                                                });
                                                _saveStudents();
                                              },
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            Text(
                                                'Fee (Rs.${s.monthlyFee.toInt()}): '),
                                            ActionChip(
                                              backgroundColor: s.isFeePaid
                                                  ? Colors.blue.shade100
                                                  : Colors.orange.shade100,
                                              label: Text(
                                                s.isFeePaid
                                                    ? 'Paid'
                                                    : 'Unpaid',
                                                style: TextStyle(
                                                  color: s.isFeePaid
                                                      ? Colors.blue.shade900
                                                      : Colors.orange.shade900,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  s.isFeePaid = !s.isFeePaid;
                                                });
                                                _saveStudents();
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddStudentSheet,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Student'),
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 11, color: Colors.black54),
              textAlign: TextAlign.center,
       
