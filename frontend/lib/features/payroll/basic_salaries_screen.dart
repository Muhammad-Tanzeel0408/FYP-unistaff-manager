import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/employee.dart';
import '../../models/salary_master.dart';
import '../../widgets/custom_text_field.dart';

class BasicSalariesScreen extends StatefulWidget {
  const BasicSalariesScreen({super.key});

  @override
  State<BasicSalariesScreen> createState() => _BasicSalariesScreenState();
}

class _BasicSalariesScreenState extends State<BasicSalariesScreen> {
  bool _isLoading = true;
  bool _isLoadingSalary = false;
  bool _isSaving = false;

  List<Department> _departments = [];
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  SalaryMaster? _employeeSalary;

  Department? _selectedDepartment;
  Employee? _selectedEmployee;

  // Editing controllers
  final _basicController = TextEditingController();
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _basicController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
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

  Future<void> _loadEmployeeSalary() async {
    if (_selectedEmployee == null) return;

    setState(() => _isLoadingSalary = true);
    try {
      final apiService = ApiService();
      final salaryMasters = await apiService.getSalaryMasters();

      // Find salary master for this employee
      final employeeSalary = salaryMasters.cast<SalaryMaster?>().firstWhere(
        (s) => s?.userId?.toString() == _selectedEmployee!.id,
        orElse: () => null,
      );

      setState(() {
        _employeeSalary = employeeSalary;
        _isLoadingSalary = false;
        if (employeeSalary != null) {
          _basicController.text = employeeSalary.basic.toStringAsFixed(2);
          _isActive = employeeSalary.isActive;
        } else {
          _clearForm();
        }
      });
    } catch (e) {
      setState(() => _isLoadingSalary = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading salary: ${e.toString()}'),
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
      _employeeSalary = null;
      _clearForm();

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
      _employeeSalary = null;
      _clearForm();
    });

    if (employee != null) {
      _loadEmployeeSalary();
    }
  }

  void _clearForm() {
    _basicController.clear();
    _isActive = true;
  }

  Future<void> _saveChanges() async {
    if (_selectedEmployee == null) return;

    final basic = double.tryParse(_basicController.text);

    if (basic == null || basic < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid basic salary'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final apiService = ApiService();

      if (_employeeSalary != null) {
        // Update existing salary master
        final data = {
          'gradeId': _employeeSalary!.gradeId,
          'userId': int.parse(_selectedEmployee!.id),
          'basic': basic,
          'effectiveAt': _employeeSalary!.effectiveAt.toIso8601String(),
          'isActive': _isActive,
        };

        await apiService.updateSalaryMaster(
          _employeeSalary!.id.toString(),
          data,
        );
      } else {
        // Create new salary master for employee
        final data = {
          'userId': int.parse(_selectedEmployee!.id),
          'basic': basic,
          'effectiveAt': DateTime.now().toIso8601String(),
          'isActive': _isActive,
        };

        await apiService.createSalaryMaster(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Basic salary saved successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Reload salary data
        await _loadEmployeeSalary();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving salary: ${e.toString()}'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Basic Salaries')),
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
                              labelText: 'Department (Optional)',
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

                  // Loading indicator for salary
                  if (_isLoadingSalary)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),

                  // Employee Salary Form
                  if (_selectedEmployee != null && !_isLoadingSalary) ...[
                    // No salary record warning
                    if (_employeeSalary == null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.yellow.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.yellow.shade600),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber,
                              color: Colors.yellow.shade800,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'No salary record exists for this employee yet. Fill in the basic salary below to create one.',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Edit Form Card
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
                                Text(
                                  _employeeSalary != null
                                      ? 'Edit Basic Salary'
                                      : 'Set Basic Salary',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_employeeSalary != null)
                                  Chip(
                                    label: Text(
                                      _employeeSalary!.isActive
                                          ? 'Active'
                                          : 'Inactive',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    backgroundColor: _employeeSalary!.isActive
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Basic Salary Field
                            CustomTextField(
                              label: 'Basic Salary (Rs.)',
                              controller: _basicController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              prefixIcon: Icons.account_balance_wallet,
                              enabled: !_isSaving,
                            ),

                            const SizedBox(height: 16),

                            // Active Switch
                            SwitchListTile(
                              title: const Text('Active Status'),
                              subtitle: Text(
                                _isActive
                                    ? 'This salary record is currently active'
                                    : 'This salary record is currently inactive',
                              ),
                              value: _isActive,
                              onChanged: _isSaving
                                  ? null
                                  : (value) {
                                      setState(() => _isActive = value);
                                    },
                              contentPadding: EdgeInsets.zero,
                            ),

                            const SizedBox(height: 24),

                            // Save Button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : _saveChanges,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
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
                                    : Text(
                                        _employeeSalary != null
                                            ? 'Save Changes'
                                            : 'Create Salary Record',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                              ),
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
                                Icons.account_balance_wallet_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Select an employee to view and edit basic salary',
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
