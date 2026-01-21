import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/attendance.dart';
import '../../providers/auth_provider.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  bool _isLoading = true;
  List<Attendance> _attendanceList = [];

  @override
  void initState() {
    super.initState();
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    // Simulate loading delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Generate dummy attendance data
    final now = DateTime.now();
    final dummyAttendance = [
      Attendance(
        id: '1',
        employeeId: 'emp001',
        date: now,
        checkIn: DateTime(now.year, now.month, now.day, 8, 30),
        checkOut: DateTime(now.year, now.month, now.day, 17, 15),
        status: 'present',
      ),
      Attendance(
        id: '2',
        employeeId: 'emp001',
        date: now.subtract(const Duration(days: 1)),
        checkIn: DateTime(now.year, now.month, now.day - 1, 9, 15),
        checkOut: DateTime(now.year, now.month, now.day - 1, 17, 30),
        status: 'late',
      ),
      Attendance(
        id: '3',
        employeeId: 'emp001',
        date: now.subtract(const Duration(days: 2)),
        checkIn: DateTime(now.year, now.month, now.day - 2, 8, 0),
        checkOut: DateTime(now.year, now.month, now.day - 2, 16, 45),
        status: 'present',
      ),
      Attendance(
        id: '4',
        employeeId: 'emp001',
        date: now.subtract(const Duration(days: 3)),
        checkIn: null,
        checkOut: null,
        status: 'absent',
      ),
      Attendance(
        id: '5',
        employeeId: 'emp001',
        date: now.subtract(const Duration(days: 4)),
        checkIn: DateTime(now.year, now.month, now.day - 4, 8, 45),
        checkOut: DateTime(now.year, now.month, now.day - 4, 17, 0),
        status: 'present',
      ),
      Attendance(
        id: '6',
        employeeId: 'emp001',
        date: now.subtract(const Duration(days: 5)),
        checkIn: DateTime(now.year, now.month, now.day - 5, 8, 20),
        checkOut: DateTime(now.year, now.month, now.day - 5, 17, 30),
        status: 'present',
      ),
    ];

    setState(() {
      _attendanceList = dummyAttendance;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _attendanceList.isEmpty
            ? const Center(child: Text('No attendance records'))
            : RefreshIndicator(
                onRefresh: _loadAttendance,
                child: ListView.builder(
                  itemCount: _attendanceList.length,
                  itemBuilder: (context, index) {
                    final attendance = _attendanceList[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        title: Text(
                          DateFormat('dd MMM yyyy').format(attendance.date),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (attendance.checkIn != null)
                              Text(
                                'Check In: ${DateFormat('HH:mm').format(attendance.checkIn!)}',
                              ),
                            if (attendance.checkOut != null)
                              Text(
                                'Check Out: ${DateFormat('HH:mm').format(attendance.checkOut!)}',
                              ),
                          ],
                        ),
                        trailing: Chip(
                          label: Text(attendance.status.toUpperCase()),
                          backgroundColor: attendance.status == 'present'
                              ? Colors.green
                              : Colors.red,
                          labelStyle: const TextStyle(color: Colors.white),
                        ),
                      ),
                    );
                  },
                ),
              ),
    );
  }
}

