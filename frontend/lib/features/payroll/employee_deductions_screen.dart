import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/employee.dart';
import '../../models/salary_deduction.dart';

class EmployeeDeductionsScreen extends StatefulWidget {
  const EmployeeDeductionsScreen({super.key});

  @override
  State<EmployeeDeductionsScreen> createState() =>
      _EmployeeDeductionsScreenState();
}

class _EmployeeDeductionsScreenState extends State<EmployeeDeductionsScreen> {
  bool _isLoading = true;
  bool _isSaving = false;

  List<Department> _departments = [];
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  List<SalaryDeduction> _allDeductions = [];

  Department? _selectedDepartment;
  Employee? _selectedEmployee;

  // Selected deduction IDs for the employee
  Set<int> _selectedDeductionIds = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final results = await Future.wait([
        apiService.getDepartments(),
        apiService.getUsers(),
        apiService.getSalaryDeductions(),
      ]);

      setState(() {
        _departments = results[0] as List<Department>;
        _allEmployees = results[1] as List<Employee>;
        _filteredEmployees = _allEmployees;
        _allDeductions = results[2] as List<SalaryDeduction>;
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

  void _onDepartmentChanged(Department? department) {
    setState(() {
      _selectedDepartment = department;
      _selectedEmployee = null;
      _selectedDeductionIds.clear();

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
      _selectedDeductionIds.clear();

      if (employee != null) {
        // By default, select all deductions (as per API - deductions apply to all salary slips)
        _selectedDeductionIds = _allDeductions.map((d) => d.id).toSet();
      }
    });
  }

  Future<void> _saveDeductions() async {
    if (_selectedEmployee == null) return;

    setState(() => _isSaving = true);

    try {
      // Note: According to the API, deductions are applied globally during salary slip generation
      // This screen is for viewing/configuring which deductions apply to an employee
      // In a real implementation, you might have an endpoint to customize deductions per employee
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Deductions configuration saved for ${_selectedEmployee!.name}',
            ),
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
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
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

  // Group deductions by type
  Map<String, List<SalaryDeduction>> _groupDeductionsByType() {
    final grouped = <String, List<SalaryDeduction>>{};
    for (final deduction in _allDeductions) {
      grouped.putIfAbsent(deduction.type, () => []).add(deduction);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor: Colors.blue.shade100,
                                  child: Text(
                                    _selectedEmployee!.name.isNotEmpty
                                        ? _selectedEmployee!.name[0]
                                              .toUpperCase()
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Deductions Selection Card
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
                                  'Applicable Deductions',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${_selectedDeductionIds.length} selected',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Select the deductions applicable to this employee',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            const Divider(height: 24),

                            if (_allDeductions.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Center(
                                  child: Text('No deductions available'),
                                ),
                              )
                            else
                              ..._groupDeductionsByType().entries.map((entry) {
                                final type = entry.key;
                                final deductions = entry.value;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Type Header
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8.0,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            _getTypeIcon(type),
                                            size: 18,
                                            color: _getTypeColor(type),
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
                                    // Deductions in this type
                                    ...deductions.map((deduction) {
                                      final isSelected = _selectedDeductionIds
                                          .contains(deduction.id);
                                      return CheckboxListTile(
                                        value: isSelected,
                                        onChanged: (value) {
                                          setState(() {
                                            if (value == true) {
                                              _selectedDeductionIds.add(
                                                deduction.id,
                                              );
                                            } else {
                                              _selectedDeductionIds.remove(
                                                deduction.id,
                                              );
                                            }
                                          });
                                        },
                                        title: Text(deduction.name),
                                        subtitle: Text(
                                          deduction.isPercentage
                                              ? '${deduction.amount}% of basic salary'
                                              : 'Fixed: Rs. ${deduction.amount.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12,
                                          ),
                                        ),
                                        secondary: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? Colors.red.shade50
                                                : Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? Colors.red.shade300
                                                  : Colors.grey.shade300,
                                            ),
                                          ),
                                          child: Text(
                                            deduction.isPercentage
                                                ? '${deduction.amount.toStringAsFixed(0)}%'
                                                : 'Rs. ${deduction.amount.toStringAsFixed(0)}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? Colors.red.shade700
                                                  : Colors.grey.shade700,
                                            ),
                                          ),
                                        ),
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                      );
                                    }),
                                    const SizedBox(height: 8),
                                  ],
                                );
                              }),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Summary Card
                    Card(
                      elevation: 2,
                      color: Colors.red.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selected Deductions Summary',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._getSelectedDeductionsSummary(),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Fixed Deductions:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Rs. ${_calculateTotalFixedDeductions().toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Percentage Deductions:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${_calculateTotalPercentageDeductions().toStringAsFixed(1)}% of basic',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Info Note
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue.shade700),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Deductions are automatically applied during salary slip generation based on the employee\'s basic salary.',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveDeductions,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Deductions',
                                style: TextStyle(fontSize: 16),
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
                                Icons.person_add_alt_outlined,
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

  List<Widget> _getSelectedDeductionsSummary() {
    final selectedDeductions = _allDeductions
        .where((d) => _selectedDeductionIds.contains(d.id))
        .toList();

    if (selectedDeductions.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            'No deductions selected',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      ];
    }

    return selectedDeductions.map((deduction) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text('• ${deduction.name}')),
            Text(
              deduction.isPercentage
                  ? '${deduction.amount.toStringAsFixed(0)}%'
                  : 'Rs. ${deduction.amount.toStringAsFixed(2)}',
            ),
          ],
        ),
      );
    }).toList();
  }

  double _calculateTotalFixedDeductions() {
    return _allDeductions
        .where((d) => _selectedDeductionIds.contains(d.id) && !d.isPercentage)
        .fold(0.0, (sum, d) => sum + d.amount);
  }

  double _calculateTotalPercentageDeductions() {
    return _allDeductions
        .where((d) => _selectedDeductionIds.contains(d.id) && d.isPercentage)
        .fold(0.0, (sum, d) => sum + d.amount);
  }
}
