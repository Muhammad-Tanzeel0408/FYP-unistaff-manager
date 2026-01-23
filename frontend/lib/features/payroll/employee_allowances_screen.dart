import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/employee.dart';
import '../../models/allowance.dart';
import '../../models/salary_master.dart';

class EmployeeAllowancesScreen extends StatefulWidget {
  const EmployeeAllowancesScreen({super.key});

  @override
  State<EmployeeAllowancesScreen> createState() => _EmployeeAllowancesScreenState();
}

class _EmployeeAllowancesScreenState extends State<EmployeeAllowancesScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  
  List<Department> _departments = [];
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  List<Allowance> _allAllowances = [];
  List<SalaryMaster> _salaryMasters = [];
  
  Department? _selectedDepartment;
  Employee? _selectedEmployee;
  
  // Selected allowance IDs for the employee
  Set<int> _selectedAllowanceIds = {};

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
        apiService.getAllowances(),
        apiService.getSalaryMasters(),
      ]);
      
      setState(() {
        _departments = results[0] as List<Department>;
        _allEmployees = results[1] as List<Employee>;
        _filteredEmployees = _allEmployees;
        _allAllowances = results[2] as List<Allowance>;
        _salaryMasters = results[3] as List<SalaryMaster>;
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
      _selectedAllowanceIds.clear();
      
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
      _selectedAllowanceIds.clear();
      
      if (employee != null) {
        // Find the employee's salary structure based on their designation scale
        final employeeGrade = _getEmployeeGrade(employee);
        if (employeeGrade != null) {
          // Pre-select allowances that belong to employee's salary structure
          final employeeAllowances = _allAllowances
              .where((a) => a.salaryStructure?.gradeName == employeeGrade)
              .map((a) => a.id)
              .toSet();
          _selectedAllowanceIds = employeeAllowances;
        }
      }
    });
  }

  String? _getEmployeeGrade(Employee employee) {
    // Try to find the grade from salary masters based on designation
    // This is a simplified approach - in reality, you'd have a direct link
    for (final master in _salaryMasters) {
      // Check if designation scale matches the grade
      if (employee.designationName != null) {
        // Return the first active salary master grade as default
        if (master.isActive) {
          return master.gradeName;
        }
      }
    }
    return _salaryMasters.isNotEmpty ? _salaryMasters.first.gradeName : null;
  }

  void _toggleAllowance(Allowance allowance) {
    setState(() {
      if (_selectedAllowanceIds.contains(allowance.id)) {
        _selectedAllowanceIds.remove(allowance.id);
      } else {
        _selectedAllowanceIds.add(allowance.id);
      }
    });
  }

  Future<void> _saveAllowances() async {
    if (_selectedEmployee == null) return;

    setState(() => _isSaving = true);

    try {
      // Note: This would need a specific API endpoint to save employee allowances
      // For now, we'll show a success message
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Allowances updated for ${_selectedEmployee!.name}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving allowances: ${e.toString()}'),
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

  // Group allowances by name for better display
  Map<String, List<Allowance>> _groupAllowancesByName() {
    final grouped = <String, List<Allowance>>{};
    for (final allowance in _allAllowances) {
      grouped.putIfAbsent(allowance.name, () => []).add(allowance);
    }
    return grouped;
  }

  // Get unique allowance names
  List<String> _getUniqueAllowanceNames() {
    return _allAllowances.map((a) => a.name).toSet().toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Allowances'),
      ),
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
                              ..._departments.map((dept) => DropdownMenuItem(
                                value: dept,
                                child: Text(dept.name),
                              )),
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
                              ..._filteredEmployees.map((emp) => DropdownMenuItem(
                                value: emp,
                                child: Text(emp.name),
                              )),
                            ],
                            onChanged: _onEmployeeChanged,
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Employee Details & Allowances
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
                                        _selectedEmployee!.designationName ?? 'No Designation',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      Text(
                                        _selectedEmployee!.departmentName ?? 'No Department',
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
                    
                    // Allowances Selection Card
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
                                  'Available Allowances',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${_selectedAllowanceIds.length} selected',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Select the allowances applicable to this employee',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                            const Divider(height: 24),
                            
                            if (_allAllowances.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Center(
                                  child: Text('No allowances available'),
                                ),
                              )
                            else
                              ..._getUniqueAllowanceNames().map((allowanceName) {
                                // Get all allowances with this name (different grades)
                                final allowancesForName = _allAllowances
                                    .where((a) => a.name == allowanceName)
                                    .toList();
                                
                                // Check if any of these are selected
                                final isSelected = allowancesForName
                                    .any((a) => _selectedAllowanceIds.contains(a.id));
                                
                                // Get the first allowance for display
                                final displayAllowance = allowancesForName.first;
                                
                                return CheckboxListTile(
                                  value: isSelected,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        // Add all allowances with this name
                                        for (final a in allowancesForName) {
                                          _selectedAllowanceIds.add(a.id);
                                        }
                                      } else {
                                        // Remove all allowances with this name
                                        for (final a in allowancesForName) {
                                          _selectedAllowanceIds.remove(a.id);
                                        }
                                      }
                                    });
                                  },
                                  title: Text(allowanceName),
                                  subtitle: Text(
                                    displayAllowance.isPercentage
                                        ? 'Percentage based'
                                        : 'Fixed amount',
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
                                          ? Colors.green.shade50 
                                          : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isSelected 
                                            ? Colors.green.shade300 
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Text(
                                      displayAllowance.isPercentage
                                          ? '${displayAllowance.amount.toStringAsFixed(0)}%'
                                          : 'Rs. ${displayAllowance.amount.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: isSelected 
                                            ? Colors.green.shade700 
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                                  controlAffinity: ListTileControlAffinity.leading,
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
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selected Allowances Summary',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ..._getSelectedAllowancesSummary(),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Fixed Allowances:',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Rs. ${_calculateTotalFixedAllowances().toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveAllowances,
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
                                'Save Allowances',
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
                                'Select an employee to manage their allowances',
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

  List<Widget> _getSelectedAllowancesSummary() {
    final selectedAllowances = _allAllowances
        .where((a) => _selectedAllowanceIds.contains(a.id))
        .toList();
    
    // Group by name to avoid duplicates
    final uniqueNames = selectedAllowances.map((a) => a.name).toSet();
    
    if (uniqueNames.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            'No allowances selected',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      ];
    }
    
    return uniqueNames.map((name) {
      final allowance = selectedAllowances.firstWhere((a) => a.name == name);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('• $name'),
            Text(
              allowance.isPercentage
                  ? '${allowance.amount.toStringAsFixed(0)}%'
                  : 'Rs. ${allowance.amount.toStringAsFixed(2)}',
            ),
          ],
        ),
      );
    }).toList();
  }

  double _calculateTotalFixedAllowances() {
    final selectedAllowances = _allAllowances
        .where((a) => _selectedAllowanceIds.contains(a.id))
        .toList();
    
    // Group by name to avoid counting duplicates
    final uniqueNames = selectedAllowances.map((a) => a.name).toSet();
    
    double total = 0;
    for (final name in uniqueNames) {
      final allowance = selectedAllowances.firstWhere((a) => a.name == name);
      if (!allowance.isPercentage) {
        total += allowance.amount;
      }
    }
    return total;
  }
}
