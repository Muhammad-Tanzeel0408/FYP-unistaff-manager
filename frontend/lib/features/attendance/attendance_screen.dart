import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/attendance.dart';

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
    // Get today's attendance for the overview cards
    final todayAttendance = _attendanceList.isNotEmpty
        ? _attendanceList.first
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAttendance,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overview Cards
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTimeCard(
                              title: 'Check-in Time',
                              time: todayAttendance?.checkIn,
                              icon: Icons.login,
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTimeCard(
                              title: 'Check-out Time',
                              time: todayAttendance?.checkOut,
                              icon: Icons.logout,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Attendance History Header
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Text(
                        'Attendance History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Attendance List
                    if (_attendanceList.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Center(child: Text('No attendance records')),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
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
                                DateFormat(
                                  'dd MMM yyyy',
                                ).format(attendance.date),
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
                                    : attendance.status == 'late'
                                    ? Colors.orange
                                    : Colors.red,
                                labelStyle: const TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTimeCard({
    required String title,
    required DateTime? time,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 4),
            Text(
              time != null ? DateFormat('HH:mm').format(time) : '--:--',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: time != null ? color : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
