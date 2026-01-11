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
    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final apiService = ApiService();
      final attendance = await apiService.getAttendance(user.id);
      setState(() {
        _attendanceList = attendance;
        _isLoading = false;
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

