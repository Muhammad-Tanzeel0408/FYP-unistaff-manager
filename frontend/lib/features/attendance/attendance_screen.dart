import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/attendance.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _isLoading = true;
  List<Attendance> _attendanceList = [];
  bool _canCheckIn = true;
  bool _canCheckOut = false;

  @override
  void initState() {
    super.initState();
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    try {
      final apiService = ApiService();
      final attendance = await apiService.getAttendance();
      setState(() {
        _attendanceList = attendance;
        _isLoading = false;
        _updateCheckInOutStatus();
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading attendance: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _updateCheckInOutStatus() {
    final today = DateTime.now();
    final todayAttendance = _attendanceList.firstWhere(
      (a) => a.date.year == today.year &&
          a.date.month == today.month &&
          a.date.day == today.day,
      orElse: () => Attendance(
        id: '',
        employeeId: '',
        date: today,
        status: 'absent',
      ),
    );

    setState(() {
      _canCheckIn = todayAttendance.checkIn == null;
      _canCheckOut = todayAttendance.checkIn != null && todayAttendance.checkOut == null;
    });
  }

  Future<void> _handleCheckIn() async {
    try {
      final apiService = ApiService();
      await apiService.checkIn();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checked in successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _loadAttendance();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleCheckOut() async {
    try {
      final apiService = ApiService();
      await apiService.checkOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checked out successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _loadAttendance();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _canCheckIn ? _handleCheckIn : null,
                    icon: const Icon(Icons.login),
                    label: const Text('Check In'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _canCheckOut ? _handleCheckOut : null,
                    icon: const Icon(Icons.logout),
                    label: const Text('Check Out'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _attendanceList.isEmpty
                    ? const Center(child: Text('No attendance records'))
                    : ListView.builder(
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
        ],
      ),
    );
  }
}

