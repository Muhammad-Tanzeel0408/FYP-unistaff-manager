import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/salary.dart';
import '../../models/salary_master.dart';
import '../../providers/auth_provider.dart';

class ViewSalaryScreen extends ConsumerStatefulWidget {
  const ViewSalaryScreen({super.key});

  @override
  ConsumerState<ViewSalaryScreen> createState() => _ViewSalaryScreenState();
}

class _ViewSalaryScreenState extends ConsumerState<ViewSalaryScreen> {
  bool _isLoading = true;
  List<SalarySlip> _salaries = [];
  SalaryMaster? _salaryStructure;
  String? _userDesignation;

  @override
  void initState() {
    super.initState();
    _loadSalaryData();
  }

  Future<void> _loadSalaryData() async {
    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final apiService = ApiService();

      // Load salary slips and salary masters concurrently
      final salaries = await apiService.getSalarySlips(user.id);
      final salaryMasters = await apiService.getSalaryMasters();
      final profile = await apiService.getProfile();

      // Find the user's salary structure - check multiple ways
      SalaryMaster? userSalaryStructure;
      
      // First, try to match based on user ID (most direct)
      for (final master in salaryMasters) {
        if (master.isActive && master.userId?.toString() == user.id) {
          userSalaryStructure = master;
          break;
        }
      }
      
      // If not found by user ID, try to match based on existing salary slips
      if (userSalaryStructure == null && salaries.isNotEmpty) {
        final latestSlip = salaries.first;
        for (final master in salaryMasters) {
          if (master.isActive && master.basic == latestSlip.basic) {
            userSalaryStructure = master;
            break;
          }
        }
      }

      setState(() {
        _salaries = salaries;
        _salaryStructure = userSalaryStructure;
        _userDesignation = profile.designationName;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading salary data: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final currencyFormat = NumberFormat.currency(
      symbol: 'Rs. ',
      decimalDigits: 2,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('View Salary')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadSalaryData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User Info Card
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.blue.shade100,
                              child: Text(
                                user?.name.isNotEmpty == true
                                    ? user!.name[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user?.name ?? 'User',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _userDesignation ?? 'No Designation',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  if (_salaryStructure != null)
                                    Text(
                                      'Grade: ${_salaryStructure!.gradeName}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Current Salary Structure
                    if (_salaryStructure != null) ...[
                      const Text(
                        'Current Salary Structure',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Salary Table Card
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              // Table
                              Table(
                                border: TableBorder.all(
                                  color: Colors.grey.shade300,
                                  width: 1,
                                ),
                                columnWidths: const {
                                  0: FlexColumnWidth(2),
                                  1: FlexColumnWidth(1.5),
                                },
                                children: [
                                  // Header
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                    ),
                                    children: const [
                                      Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Component',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Amount',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Basic Salary
                                  TableRow(
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text('Basic Salary'),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: Text(
                                          currencyFormat.format(
                                            _salaryStructure!.basic,
                                          ),
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Allowances Header
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                    ),
                                    children: const [
                                      Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Allowances',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(''),
                                      ),
                                    ],
                                  ),
                                  // Individual Allowances
                                  if (_salaryStructure!.allowances != null)
                                    ..._salaryStructure!.allowances!.map(
                                      (allowance) => TableRow(
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 24.0,
                                              top: 12.0,
                                              bottom: 12.0,
                                              right: 12.0,
                                            ),
                                            child: Text(
                                              '• ${allowance.name}',
                                              style: TextStyle(
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(12.0),
                                            child: Text(
                                              allowance.isPercentage
                                                  ? '${allowance.amount.toStringAsFixed(0)}%'
                                                  : currencyFormat.format(
                                                      allowance.amount,
                                                    ),
                                              textAlign: TextAlign.right,
                                              style: TextStyle(
                                                color: Colors.green.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  // Total Allowances
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                    ),
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Total Allowances',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(12.0),
                                        child: Text(
                                          currencyFormat.format(
                                            _salaryStructure!.totalAllowances,
                                          ),
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.green.shade700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Deductions Note (now managed separately)
                                  TableRow(
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade50,
                                    ),
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Deductions',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.all(12.0),
                                        child: Text(
                                          'Applied at slip generation',
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontStyle: FontStyle.italic,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Net Salary
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade700,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Gross Salary',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      currencyFormat.format(
                                        _salaryStructure!.basic +
                                            _salaryStructure!.totalAllowances,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Formula
                              Text(
                                'Basic (${currencyFormat.format(_salaryStructure!.basic)}) + '
                                'Allowances (${currencyFormat.format(_salaryStructure!.totalAllowances)})',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '* Deductions are calculated at salary slip generation',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey.shade500,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.account_balance_wallet_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Salary structure not created yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Please contact Director Accounts to set up your salary structure',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Salary History
                    if (_salaries.isNotEmpty) ...[
                      const Text(
                        'Salary History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.history,
                                    color: Colors.blue.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Salary Slips (${_salaries.length})',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              // Salary slips list
                              ..._salaries.asMap().entries.map(
                                (entry) {
                                  final index = entry.key;
                                  final salary = entry.value;
                                  return Column(
                                    children: [
                                      ExpansionTile(
                                        title: Text('${salary.monthName} ${salary.year}'),
                                        subtitle: Text(
                                          'Net Pay: ${currencyFormat.format(salary.netPay)}',
                                        ),
                                        leading: CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.blue.shade100,
                                          child: Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue.shade700,
                                            ),
                                          ),
                                        ),
                                        children: [
                                          Container(
                                            margin: const EdgeInsets.symmetric(horizontal: 16),
                                            padding: const EdgeInsets.all(16.0),
                                            decoration: BoxDecoration(
                                              color: Colors.grey.shade50,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                _buildInfoRow(
                                                  'Basic Salary',
                                                  currencyFormat.format(salary.basic),
                                                ),
                                                _buildInfoRow(
                                                  'Total Allowances',
                                                  currencyFormat.format(
                                                    salary.totalAllowances,
                                                  ),
                                                  valueColor: Colors.green,
                                                ),
                                                _buildInfoRow(
                                                  'Deductions',
                                                  '- ${currencyFormat.format(salary.deductions)}',
                                                  valueColor: Colors.red,
                                                ),
                                                const Divider(),
                                                _buildInfoRow(
                                                  'Net Pay',
                                                  currencyFormat.format(salary.netPay),
                                                  isBold: true,
                                                ),
                                                if (salary.createdAt != null)
                                                  _buildInfoRow(
                                                    'Generated Date',
                                                    DateFormat(
                                                      'dd MMM yyyy',
                                                    ).format(salary.createdAt!),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                        ],
                                      ),
                                      if (index < _salaries.length - 1)
                                        Divider(
                                          height: 1,
                                          color: Colors.grey.shade300,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      // Empty salary history state
                      const Text(
                        'Salary History',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No salary slips generated yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Salary slips will appear here once generated',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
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
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
