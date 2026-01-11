import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/salary.dart';
import '../../providers/auth_provider.dart';

class ViewSalaryScreen extends ConsumerStatefulWidget {
  const ViewSalaryScreen({super.key});

  @override
  ConsumerState<ViewSalaryScreen> createState() => _ViewSalaryScreenState();
}

class _ViewSalaryScreenState extends ConsumerState<ViewSalaryScreen> {
  bool _isLoading = true;
  List<SalarySlip> _salaries = [];

  @override
  void initState() {
    super.initState();
    _loadSalaries();
  }

  Future<void> _loadSalaries() async {
    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final apiService = ApiService();
      final salaries = await apiService.getSalarySlips(user.id);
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
                          title: Text('${salary.monthName} ${salary.year}'),
                          subtitle: Text(
                            'Net Salary: ${NumberFormat.currency(symbol: '₹').format(salary.netSalary)}',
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
                                        .format(salary.basic),
                                  ),
                                  _buildInfoRow(
                                    'Allowances',
                                    NumberFormat.currency(symbol: '₹')
                                        .format(salary.allowances),
                                  ),
                                  _buildInfoRow(
                                    'Deductions',
                                    NumberFormat.currency(symbol: '₹')
                                        .format(salary.deductions),
                                  ),
                                  const Divider(),
                                  _buildInfoRow(
                                    'Net Salary',
                                    NumberFormat.currency(symbol: '₹')
                                        .format(salary.netSalary),
                                    isBold: true,
                                  ),
                                  if (salary.createdAt != null)
                                    _buildInfoRow(
                                      'Generated Date',
                                      DateFormat('dd MMM yyyy')
                                          .format(salary.createdAt!),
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

