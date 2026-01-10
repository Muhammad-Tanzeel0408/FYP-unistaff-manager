import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/salary.dart';

class ViewSalaryScreen extends StatefulWidget {
  const ViewSalaryScreen({super.key});

  @override
  State<ViewSalaryScreen> createState() => _ViewSalaryScreenState();
}

class _ViewSalaryScreenState extends State<ViewSalaryScreen> {
  bool _isLoading = true;
  List<Salary> _salaries = [];

  @override
  void initState() {
    super.initState();
    _loadSalaries();
  }

  Future<void> _loadSalaries() async {
    try {
      final apiService = ApiService();
      final salaries = await apiService.getSalaries();
      setState(() {
        _salaries = salaries;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading salaries: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    return status.toLowerCase() == 'paid' ? Colors.green : Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('View Salary'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _salaries.isEmpty
              ? const Center(child: Text('No salary records'))
              : RefreshIndicator(
                  onRefresh: _loadSalaries,
                  child: ListView.builder(
                    itemCount: _salaries.length,
                    itemBuilder: (context, index) {
                      final salary = _salaries[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ExpansionTile(
                          title: Text('${salary.month} ${salary.year}'),
                          subtitle: Text(
                            'Net Salary: ${NumberFormat.currency(symbol: '₹').format(salary.netSalary)}',
                          ),
                          trailing: Chip(
                            label: Text(salary.status.toUpperCase()),
                            backgroundColor: _getStatusColor(salary.status),
                            labelStyle: const TextStyle(color: Colors.white),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildInfoRow(
                                    'Basic Salary',
                                    NumberFormat.currency(symbol: '₹')
                                        .format(salary.basicSalary),
                                  ),
                                  if (salary.allowances != null)
                                    _buildInfoRow(
                                      'Allowances',
                                      NumberFormat.currency(symbol: '₹')
                                          .format(salary.allowances!),
                                    ),
                                  if (salary.deductions != null)
                                    _buildInfoRow(
                                      'Deductions',
                                      NumberFormat.currency(symbol: '₹')
                                          .format(salary.deductions!),
                                    ),
                                  const Divider(),
                                  _buildInfoRow(
                                    'Net Salary',
                                    NumberFormat.currency(symbol: '₹')
                                        .format(salary.netSalary),
                                    isBold: true,
                                  ),
                                  if (salary.paidDate != null)
                                    _buildInfoRow(
                                      'Paid Date',
                                      DateFormat('dd MMM yyyy')
                                          .format(salary.paidDate!),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 18 : 16,
            ),
          ),
        ],
      ),
    );
  }
}

