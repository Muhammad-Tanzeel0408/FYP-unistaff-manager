import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/employee.dart';
import '../../models/salary_deduction.dart';
import '../../models/allowance.dart';
import '../../widgets/custom_text_field.dart';

class EmployeeDeductionsScreen extends StatefulWidget {
  const EmployeeDeductionsScreen({super.key});

  @override
  State<EmployeeDeductionsScreen> createState() =>
      _EmployeeDeductionsScreenState();
}

class _EmployeeDeductionsScreenState extends State<EmployeeDeductionsScreen> {
  bool _isLoading = true;
  bool _isLoadingDeductions = false;

  List<Department> _departments = [];
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  List<SalaryDeduction> _employeeDeductions = [];
  SalaryStructureInfo? _salaryStructure;

  Department? _selectedDepartment;
  Employee? _selectedEmployee;

  final List<String> _deductionTypes = ['Tax', 'ProvidentFund', 'Other'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final apiService = ApiService();
      final results = await Future.wait([
        apiService.getDepartments(),
        apiService.getUsers(),
      ]);

      setState(() {
        _departments = results[0] as List<Department>;
        _allEmployees = results[1] as List<Employee>;
        _filteredEmployees = _allEmployees;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadEmployeeDeductions() async {
    if (_selectedEmployee == null) return;

    setState(() => _isLoadingDeductions = true);
    try {
      final apiService = ApiService();
      final response = await apiService.getUserDeductions(
        int.parse(_selectedEmployee!.id),
      );
      setState(() {
        _employeeDeductions = response.deductions;
        _salaryStructure = response.salaryStructure;
        _isLoadingDeductions = false;
      });
    } catch (e) {
      setState(() => _isLoadingDeductions = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading deductions: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveDeductions() async {
    if (_selectedEmployee == null) return;

    try {
      final apiService = ApiService();
      final deductionsData = _employeeDeductions
          .map(
            (d) => {
              'type': d.type,
              'name': d.name,
              'amount': d.amount,
              'isPercentage': d.isPercentage,
            },
          )
          .toList();

      final response = await apiService.setUserDeductions(
        int.parse(_selectedEmployee!.id),
        deductionsData,
        basic: _salaryStructure?.basic,
        gradeId: _salaryStructure?.gradeId,
      );

      setState(() {
        _employeeDeductions = response.deductions;
        _salaryStructure = response.salaryStructure;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Deductions saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving deductions: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onDepartmentChanged(Department? department) {
    setState(() {
      _selectedDepartment = department;
      _selectedEmployee = null;
      _employeeDeductions.clear();
      _salaryStructure = null;

      if (department != null) {
        _filteredEmployees = _allEmployees
            .where((emp) => emp.departmentId == department.id)
            .toList();
      } else {
        _filteredEmployees = _allEmployees;
      }
    });
  }

  void _onEmployeeChanged(Employee? employee) {
    setState(() {
      _selectedEmployee = employee;
      _employeeDeductions.clear();
      _salaryStructure = null;
    });

    if (employee != null) {
      _loadEmployeeDeductions();
    }
  }

  String _getTypeDisplayName(String type) {
    switch (type) {
      case 'Tax':
        return 'Tax';
      case 'ProvidentFund':
        return 'Provident Fund';
      case 'Other':
        return 'Other';
      default:
        return type;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Tax':
        return Colors.red;
      case 'ProvidentFund':
        return Colors.blue;
      case 'Other':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Tax':
        return Icons.receipt_long;
      case 'ProvidentFund':
        return Icons.savings;
      case 'Other':
        return Icons.remove_circle_outline;
      default:
        return Icons.money_off;
    }
  }

  Future<void> _showAddDeductionDialog() async {
    if (_selectedEmployee == null) return;

    final nameController = TextEditingController();
    final amountController = TextEditingController();
    String selectedType = 'Other';
    bool isPercentage = false;
    bool isSaving = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Deduction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Deduction Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _deductionTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getTypeDisplayName(type)),
                    );
                  }).toList(),
                  onChanged: isSaving
                      ? null
                      : (value) {
                          setDialogState(() => selectedType = value ?? 'Other');
                        },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Deduction Name',
                  controller: nameController,
                  hint: 'e.g., Income Tax, PF Contribution',
                  enabled: !isSaving,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Amount',
                  controller: amountController,
                  hint: 'Enter amount',
                  keyboardType: TextInputType.number,
                  enabled: !isSaving,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Is Percentage'),
                  subtitle: Text(
                    isPercentage
                        ? 'Calculated as % of basic salary'
                        : 'Fixed amount',
                  ),
                  value: isPercentage,
                  onChanged: isSaving
                      ? null
                      : (value) {
                          setDialogState(() => isPercentage = value ?? false);
                        },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (nameController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter deduction name'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      final amount = double.tryParse(amountController.text);
                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a valid amount'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);

                      try {
                        final newDeduction = SalaryDeduction(
                          id: 0,
                          type: selectedType,
                          name: nameController.text.trim(),
                          amount: amount,
                          isPercentage: isPercentage,
                        );

                        final apiService = ApiService();
                        final deductionsData = [
                          ..._employeeDeductions.map(
                            (d) => {
                              'type': d.type,
                              'name': d.name,
                              'amount': d.amount,
                              'isPercentage': d.isPercentage,
                            },
                          ),
                          {
                            'type': newDeduction.type,
                            'name': newDeduction.name,
                            'amount': newDeduction.amount,
                            'isPercentage': newDeduction.isPercentage,
                          },
                        ];

                        final response = await apiService.setUserDeductions(
                          int.parse(_selectedEmployee!.id),
                          deductionsData,
                          basic: _salaryStructure?.basic,
                          gradeId: _salaryStructure?.gradeId,
                        );

                        _employeeDeductions = response.deductions;
                        _salaryStructure = response.salaryStructure;

                        Navigator.pop(context, true);
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: ${e.toString()}'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Deduction added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _showEditDeductionDialog(
    SalaryDeduction deduction,
    int index,
  ) async {
    final nameController = TextEditingController(text: deduction.name);
    final amountController = TextEditingController(
      text: deduction.amount.toStringAsFixed(2),
    );
    String selectedType = deduction.type;
    bool isPercentage = deduction.isPercentage;

    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Deduction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Deduction Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _deductionTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getTypeDisplayName(type)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedType = value ?? 'Other');
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Deduction Name',
                  controller: nameController,
                  hint: 'e.g., Income Tax, PF Contribution',
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Amount',
                  controller: amountController,
                  hint: 'Enter amount',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Is Percentage'),
                  subtitle: Text(
                    isPercentage
                        ? 'Calculated as % of basic salary'
                        : 'Fixed amount',
                  ),
                  value: isPercentage,
                  onChanged: (value) {
                    setDialogState(() => isPercentage = value ?? false);
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter deduction name'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid amount'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context, {
                  'type': selectedType,
                  'name': nameController.text.trim(),
                  'amount': amount,
                  'isPercentage': isPercentage,
                });
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      // Update local list and save
      final updatedDeduction = deduction.copyWith(
        type: result['type'],
        name: result['name'],
        amount: result['amount'],
        isPercentage: result['isPercentage'],
      );
      setState(() {
        _employeeDeductions[index] = updatedDeduction;
      });
      await _saveDeductions();
    }
  }

  Future<void> _deleteDeduction(SalaryDeduction deduction, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Deduction'),
        content: Text('Are you sure you want to delete "${deduction.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Remove from local list and save
      setState(() {
        _employeeDeductions.removeAt(index);
      });
      await _saveDeductions();
    }
  }

  double _calculateTotalDeductions() {
    return _employeeDeductions
        .where((d) => !d.isPercentage)
        .fold(0.0, (sum, d) => sum + d.amount);
  }

  // Group deductions by type
  Map<String, List<SalaryDeduction>> _groupDeductionsByType() {
    final grouped = <String, List<SalaryDeduction>>{};
    for (final deduction in _employeeDeductions) {
      grouped.putIfAbsent(deduction.type, () => []).add(deduction);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: 'Rs. ',
      decimalDigits: 2,
    );
    final groupedDeductions = _groupDeductionsByType();

    return Scaffold(
      appBar: AppBar(title: const Text('Employee Deductions')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Filters Card
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Select Employee',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Department Dropdown
                          DropdownButtonFormField<Department>(
                            value: _selectedDepartment,
                            decoration: const InputDecoration(
                              labelText: 'Department',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.business),
                            ),
                            items: [
                              const DropdownMenuItem<Department>(
                                value: null,
                                child: Text('All Departments'),
                              ),
                              ..._departments.map(
                                (dept) => DropdownMenuItem(
                                  value: dept,
                                  child: Text(dept.name),
                                ),
                              ),
                            ],
                            onChanged: _onDepartmentChanged,
                          ),

                          const SizedBox(height: 16),

                          // Employee Dropdown
                          DropdownButtonFormField<Employee>(
                            value: _selectedEmployee,
                            decoration: const InputDecoration(
                              labelText: 'Employee',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.person),
                            ),
                            items: [
                              const DropdownMenuItem<Employee>(
                                value: null,
                                child: Text('Select an Employee'),
                              ),
                              ..._filteredEmployees.map(
                                (emp) => DropdownMenuItem(
                                  value: emp,
                                  child: Text(emp.name),
                                ),
                              ),
                            ],
                            onChanged: _onEmployeeChanged,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Employee Details & Deductions
                  if (_selectedEmployee != null) ...[
                    // Employee Info Card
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
                                _selectedEmployee!.name.isNotEmpty
                                    ? _selectedEmployee!.name[0].toUpperCase()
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
                                    _selectedEmployee!.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _selectedEmployee!.designationName ??
                                        'No Designation',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    _selectedEmployee!.departmentName ??
                                        'No Department',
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

                    // Deductions Card
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Deductions',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: _showAddDeductionDialog,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add'),
                                ),
                              ],
                            ),
                            const Divider(height: 24),

                            if (_isLoadingDeductions)
                              const Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_employeeDeductions.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.remove_circle_outline,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'No deductions assigned yet',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      Text(
                                        'Click "Add" to add deductions',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ...groupedDeductions.entries.map((entry) {
                                final type = entry.key;
                                final deductions = entry.value;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8.0,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _getTypeIcon(type),
                                            color: _getTypeColor(type),
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            _getTypeDisplayName(type),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: _getTypeColor(type),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ...deductions.map((deduction) {
                                      // Find the index in the original list
                                      final originalIndex = _employeeDeductions
                                          .indexOf(deduction);
                                      return ListTile(
                                        contentPadding: const EdgeInsets.only(
                                          left: 28,
                                        ),
                                        title: Text(deduction.name),
                                        subtitle: Text(
                                          deduction.isPercentage
                                              ? '${deduction.amount}% of basic salary'
                                              : 'Fixed amount',
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                deduction.isPercentage
                                                    ? '${deduction.amount.toStringAsFixed(0)}%'
                                                    : currencyFormat.format(
                                                        deduction.amount,
                                                      ),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.red.shade700,
                                                ),
                                              ),
                                            ),
                                            PopupMenuButton<String>(
                                              onSelected: (value) {
                                                if (value == 'edit') {
                                                  _showEditDeductionDialog(
                                                    deduction,
                                                    originalIndex,
                                                  );
                                                } else if (value == 'delete') {
                                                  _deleteDeduction(
                                                    deduction,
                                                    originalIndex,
                                                  );
                                                }
                                              },
                                              itemBuilder: (context) => [
                                                const PopupMenuItem(
                                                  value: 'edit',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.edit,
                                                        size: 18,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text('Edit'),
                                                    ],
                                                  ),
                                                ),
                                                const PopupMenuItem(
                                                  value: 'delete',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.delete,
                                                        size: 18,
                                                        color: Colors.red,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Text(
                                                        'Delete',
                                                        style: TextStyle(
                                                          color: Colors.red,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                    const Divider(height: 1),
                                  ],
                                );
                              }),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Summary Card
                    if (_employeeDeductions.isNotEmpty)
                      Card(
                        elevation: 2,
                        color: Colors.red.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Summary',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Fixed Deductions:'),
                                  Text(
                                    currencyFormat.format(
                                      _calculateTotalDeductions(),
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Percentage Based:'),
                                  Text(
                                    '${_employeeDeductions.where((d) => d.isPercentage).length} deduction(s)',
                                    style: TextStyle(
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ] else ...[
                    // Empty State
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.person_search,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Select an employee to manage their deductions',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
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
    );
  }
}
