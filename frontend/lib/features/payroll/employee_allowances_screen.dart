import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/employee.dart';
import '../../models/allowance.dart';
import '../../widgets/custom_text_field.dart';

class EmployeeAllowancesScreen extends StatefulWidget {
  const EmployeeAllowancesScreen({super.key});

  @override
  State<EmployeeAllowancesScreen> createState() =>
      _EmployeeAllowancesScreenState();
}

class _EmployeeAllowancesScreenState extends State<EmployeeAllowancesScreen> {
  bool _isLoading = true;
  bool _isLoadingAllowances = false;

  List<Department> _departments = [];
  List<Employee> _allEmployees = [];
  List<Employee> _filteredEmployees = [];
  List<Allowance> _employeeAllowances = [];
  SalaryStructureInfo? _salaryStructure;

  Department? _selectedDepartment;
  Employee? _selectedEmployee;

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

  Future<void> _loadEmployeeAllowances() async {
    if (_selectedEmployee == null) return;

    setState(() => _isLoadingAllowances = true);
    try {
      final apiService = ApiService();
      final response = await apiService.getUserAllowances(
        int.parse(_selectedEmployee!.id),
      );
      setState(() {
        _employeeAllowances = response.allowances;
        _salaryStructure = response.salaryStructure;
        _isLoadingAllowances = false;
      });
    } catch (e) {
      setState(() => _isLoadingAllowances = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading allowances: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveAllowances() async {
    if (_selectedEmployee == null) return;

    try {
      final apiService = ApiService();
      final allowancesData = _employeeAllowances
          .map(
            (a) => {
              'name': a.name,
              'amount': a.amount,
              'isPercentage': a.isPercentage,
            },
          )
          .toList();

      final response = await apiService.setUserAllowances(
        int.parse(_selectedEmployee!.id),
        allowancesData,
        basic: _salaryStructure?.basic,
        gradeId: _salaryStructure?.gradeId,
      );

      setState(() {
        _employeeAllowances = response.allowances;
        _salaryStructure = response.salaryStructure;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Allowances saved successfully'),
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
    }
  }

  void _onDepartmentChanged(Department? department) {
    setState(() {
      _selectedDepartment = department;
      _selectedEmployee = null;
      _employeeAllowances.clear();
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
      _employeeAllowances.clear();
      _salaryStructure = null;
    });

    if (employee != null) {
      _loadEmployeeAllowances();
    }
  }

  Future<void> _showAddAllowanceDialog() async {
    if (_selectedEmployee == null) return;

    final nameController = TextEditingController();
    final amountController = TextEditingController();
    bool isPercentage = false;
    bool isSaving = false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Allowance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  label: 'Allowance Name',
                  controller: nameController,
                  hint: 'e.g., House Rent, Medical',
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
                            content: Text('Please enter allowance name'),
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
                        final newAllowance = Allowance(
                          id: 0,
                          name: nameController.text.trim(),
                          amount: amount,
                          isPercentage: isPercentage,
                        );

                        final apiService = ApiService();
                        final allowancesData = [
                          ..._employeeAllowances.map(
                            (a) => {
                              'name': a.name,
                              'amount': a.amount,
                              'isPercentage': a.isPercentage,
                            },
                          ),
                          {
                            'name': newAllowance.name,
                            'amount': newAllowance.amount,
                            'isPercentage': newAllowance.isPercentage,
                          },
                        ];

                        final response = await apiService.setUserAllowances(
                          int.parse(_selectedEmployee!.id),
                          allowancesData,
                          basic: _salaryStructure?.basic,
                          gradeId: _salaryStructure?.gradeId,
                        );

                        _employeeAllowances = response.allowances;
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
            content: Text('Allowance added successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _showEditAllowanceDialog(Allowance allowance, int index) async {
    final nameController = TextEditingController(text: allowance.name);
    final amountController = TextEditingController(
      text: allowance.amount.toStringAsFixed(2),
    );
    bool isPercentage = allowance.isPercentage;

    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Allowance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  label: 'Allowance Name',
                  controller: nameController,
                  hint: 'e.g., House Rent, Medical',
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
                      content: Text('Please enter allowance name'),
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
      final updatedAllowance = allowance.copyWith(
        name: result['name'],
        amount: result['amount'],
        isPercentage: result['isPercentage'],
      );
      setState(() {
        _employeeAllowances[index] = updatedAllowance;
      });
      await _saveAllowances();
    }
  }

  Future<void> _deleteAllowance(Allowance allowance, int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Allowance'),
        content: Text('Are you sure you want to delete "${allowance.name}"?'),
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
        _employeeAllowances.removeAt(index);
      });
      await _saveAllowances();
    }
  }

  double _calculateTotalAllowances() {
    return _employeeAllowances
        .where((a) => !a.isPercentage)
        .fold(0.0, (sum, a) => sum + a.amount);
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(
      symbol: 'Rs. ',
      decimalDigits: 2,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Employee Allowances')),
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

                  // Employee Details & Allowances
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

                    // Allowances Card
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
                                  'Allowances',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: _showAddAllowanceDialog,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add'),
                                ),
                              ],
                            ),
                            const Divider(height: 24),

                            if (_isLoadingAllowances)
                              const Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_employeeAllowances.isEmpty)
                              const Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.card_giftcard_outlined,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'No allowances assigned yet',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      Text(
                                        'Click "Add" to add allowances',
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
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _employeeAllowances.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final allowance = _employeeAllowances[index];
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.green.shade100,
                                      child: Icon(
                                        Icons.card_giftcard,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                    title: Text(allowance.name),
                                    subtitle: Text(
                                      allowance.isPercentage
                                          ? '${allowance.amount}% of basic salary'
                                          : 'Fixed amount',
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade50,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            allowance.isPercentage
                                                ? '${allowance.amount.toStringAsFixed(0)}%'
                                                : currencyFormat.format(
                                                    allowance.amount,
                                                  ),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green.shade700,
                                            ),
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _showEditAllowanceDialog(
                                                allowance,
                                                index,
                                              );
                                            } else if (value == 'delete') {
                                              _deleteAllowance(
                                                allowance,
                                                index,
                                              );
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            const PopupMenuItem(
                                              value: 'edit',
                                              child: Row(
                                                children: [
                                                  Icon(Icons.edit, size: 18),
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
                                },
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Summary Card
                    if (_employeeAllowances.isNotEmpty)
                      Card(
                        elevation: 2,
                        color: Colors.blue.shade50,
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
                                  const Text('Total Fixed Allowances:'),
                                  Text(
                                    currencyFormat.format(
                                      _calculateTotalAllowances(),
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade700,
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
                                    '${_employeeAllowances.where((a) => a.isPercentage).length} allowance(s)',
                                    style: TextStyle(
                                      color: Colors.blue.shade700,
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
}
