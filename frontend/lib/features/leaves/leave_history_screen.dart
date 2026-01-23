import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/leave.dart';

class LeaveHistoryScreen extends StatefulWidget {
  const LeaveHistoryScreen({super.key});

  @override
  State<LeaveHistoryScreen> createState() => _LeaveHistoryScreenState();
}

class _LeaveHistoryScreenState extends State<LeaveHistoryScreen> {
  bool _isLoading = true;
  List<Leave> _leaves = [];
  Map<String, dynamic>? _leaveBalance;
  Map<String, dynamic>? _leaveStats;
  String _selectedFilter = 'All';

  List<Leave> get _filteredLeaves {
    if (_selectedFilter == 'All') return _leaves;

    final now = DateTime.now();
    DateTime cutoffDate;

    switch (_selectedFilter) {
      case 'Past 3 Days':
        cutoffDate = now.subtract(const Duration(days: 3));
        break;
      case 'Past Week':
        cutoffDate = now.subtract(const Duration(days: 7));
        break;
      case 'Past Month':
        cutoffDate = now.subtract(const Duration(days: 30));
        break;
      default:
        return _leaves;
    }

    return _leaves
        .where((leave) => leave.fromDate.isAfter(cutoffDate))
        .toList();
  }

  List<Map<String, dynamic>> get _leaveBalanceData {
    if (_leaveStats == null || _leaveStats!['leaveTypeStats'] == null) {
      return [];
    }
    final leaveTypeStats = _leaveStats!['leaveTypeStats'] as List<dynamic>;
    return leaveTypeStats.map((stat) {
      final leaveType = stat['leaveType'] as Map<String, dynamic>;
      final statistics = stat['statistics'] as Map<String, dynamic>;
      return {
        'type': leaveType['name'],
        'total': statistics['totalAllowedDays'],
        'consumed': statistics['consumedDays'],
        'remaining': statistics['remainingDays'],
      };
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadLeaves();
  }

  Future<void> _loadLeaves() async {
    try {
      final apiService = ApiService();

      // Load all data concurrently
      final results = await Future.wait([
        apiService.getLeaves(),
        apiService.getLeaveBalance(),
        apiService.getLeaveStats(),
      ]);

      setState(() {
        _leaves = results[0] as List<Leave>;
        _leaveBalance = results[1] as Map<String, dynamic>;
        _leaveStats = results[2] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading leaves: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave History')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Leave Balance Table
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Leave Balance',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Table(
                              border: TableBorder.all(
                                color: Colors.grey.shade300,
                                width: 1,
                              ),
                              columnWidths: const {
                                0: FlexColumnWidth(2),
                                1: FlexColumnWidth(1),
                                2: FlexColumnWidth(1),
                                3: FlexColumnWidth(1),
                              },
                              children: [
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                  ),
                                  children: const [
                                    Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Leave Type',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Total',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Consumed',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: Text(
                                        'Remaining',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_leaveBalanceData.isEmpty)
                                  const TableRow(
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'No data available',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ),
                                      SizedBox(),
                                      SizedBox(),
                                      SizedBox(),
                                    ],
                                  )
                                else
                                  ..._leaveBalanceData.map(
                                    (data) => TableRow(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Text(data['type']),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Text(
                                            '${data['total']}',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Text(
                                            '${data['consumed']}',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.orange.shade700,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(12.0),
                                          child: Text(
                                            '${data['remaining']}',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.green.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Leave History Header with Filter
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Leaves',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        DropdownButton<String>(
                          value: _selectedFilter,
                          items:
                              ['All', 'Past 3 Days', 'Past Week', 'Past Month']
                                  .map(
                                    (filter) => DropdownMenuItem(
                                      value: filter,
                                      child: Text(filter),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedFilter = value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  // Leave History List
                  _filteredLeaves.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Center(child: Text('No leave applications')),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _filteredLeaves.length,
                          itemBuilder: (context, index) {
                            final leave = _filteredLeaves[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              child: ExpansionTile(
                                title: Text(leave.leaveType),
                                subtitle: Text(
                                  '${DateFormat('dd MMM yyyy').format(leave.fromDate)} - ${DateFormat('dd MMM yyyy').format(leave.toDate)}',
                                ),
                                trailing: Chip(
                                  label: Text(leave.status.toUpperCase()),
                                  backgroundColor: _getStatusColor(
                                    leave.status,
                                  ),
                                  labelStyle: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildInfoRow(
                                          'Days',
                                          '${leave.days} days',
                                        ),
                                        _buildInfoRow('Reason', leave.reason),
                                        if (leave.reviewComments != null)
                                          _buildInfoRow(
                                            'Review Comments',
                                            leave.reviewComments!,
                                          ),
                                        if (leave.createdAt != null)
                                          _buildInfoRow(
                                            'Applied on',
                                            DateFormat(
                                              'dd MMM yyyy HH:mm',
                                            ).format(leave.createdAt!),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewCard(
    String title,
    String value,
    String subtitle,
    Color color,
    IconData icon,
  ) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
