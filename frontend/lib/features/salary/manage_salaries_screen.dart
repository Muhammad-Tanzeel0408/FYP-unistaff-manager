import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/salary_master.dart';
import '../../models/grade.dart';
import '../../models/employee.dart';
import '../../widgets/custom_text_field.dart';

class ManageSalariesScreen extends StatefulWidget {
  const ManageSalariesScreen({super.key});

  @override
  State<ManageSalariesScreen> createState() => _ManageSalariesScreenState();
}

class _ManageSalariesScreenState extends State<ManageSalariesScreen> {
  bool _isLoading = true;
  List<SalaryMaster> _salaries = [];
  List<Grade> _grades = [];
  List<Employee> _users = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final results = await Future.wait([
        apiService.getSalaryMasters(),
        apiService.getGrades(),
        apiService.getUsers(),
      ]);
      setState(() {
        _salaries = results[0] as List<SalaryMaster>;
        _grades = results[1] as List<Grade>;
        _users = results[2] as List<Employee>;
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

  Future<void> _showAddEditDialog({SalaryMaster? salary}) async {
    int? selectedGradeId = salary?.gradeId;
    int? selectedUserId = salary?.userId;
    final basicController = TextEditingController(
      text: salary?.basic.toString() ?? '',
    );
    DateTime selectedDate = salary?.effectiveAt ?? DateTime.now();
    bool isActive = salary?.isActive ?? true;

    // Allowances list - populate from existing salary if editing
    List<Map<String, dynamic>> allowances = [
      {'name': 'House Rent Allowance', 'amount': 0.0, 'isPercentage': false},
      {'name': 'Medical Allowance', 'amount': 0.0, 'isPercentage': false},
      {'name': 'Transport Allowance', 'amount': 0.0, 'isPercentage': false},
    ];

    // If editing, populate with existing allowances
    if (salary?.allowances != null) {
      for (var existingAllowance in salary!.allowances!) {
        final index = allowances.indexWhere(
          (a) => a['name'] == existingAllowance.name,
        );
        if (index != -1) {
          allowances[index]['amount'] = existingAllowance.amount;
          allowances[index]['isPercentage'] = existingAllowance.isPercentage;
        }
      }
    }

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            salary == null ? 'Add Salary Structure' : 'Edit Salary Structure',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Grade dropdown
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: 'Grade (e.g., BPS-21)',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedGradeId,
                  items: _grades.map((grade) {
                    return DropdownMenuItem<int>(
                      value: grade.id,
                      child: Text(grade.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedGradeId = value);
                  },
                ),
                const SizedBox(height: 16),
                // User dropdown (optional - null for grade-based template)
                DropdownButtonFormField<int?>(
                  decoration: const InputDecoration(
                    labelText:
                        'User (Optional - leave empty for grade template)',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedUserId,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('None (Grade-based template)'),
                    ),
                    ..._users.map((user) {
                      return DropdownMenuItem<int?>(
                        value: int.tryParse(user.id),
                        child: Text(user.name),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setDialogState(() => selectedUserId = value);
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Basic Salary',
                  controller: basicController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                // Allowances section
                const Text(
                  'Allowances',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...allowances.asMap().entries.map((entry) {
                  final index = entry.key;
                  final allowance = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Expanded(flex: 2, child: Text(allowance['name'])),
                        Expanded(
                          child: TextFormField(
                            initialValue: allowance['amount'].toString(),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (value) {
                              allowances[index]['amount'] =
                                  double.tryParse(value) ?? 0.0;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 60,
                          child: CheckboxListTile(
                            title: const Text(
                              '%',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: allowance['isPercentage'],
                            onChanged: (value) {
                              setDialogState(() {
                                allowances[index]['isPercentage'] =
                                    value ?? false;
                              });
                            },
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Effective Date',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                  ),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (value) {
                    setDialogState(() => isActive = value ?? true);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedGradeId == null || basicController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Grade and basic salary are required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final apiService = ApiService();
                  final basic = double.tryParse(basicController.text);

                  if (basic == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Invalid basic salary'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  // Filter out allowances with zero amounts
                  final validAllowances = allowances
                      .where((allowance) => allowance['amount'] > 0)
                      .toList();

                  final data = {
                    'gradeId': selectedGradeId,
                    'userId': selectedUserId,
                    'basic': basic,
                    'effectiveAt': selectedDate.toIso8601String(),
                    'isActive': isActive,
                    'allowances': validAllowances,
                  };

                  if (salary == null) {
                    await apiService.createSalaryMaster(data);
                  } else {
                    await apiService.updateSalaryMaster(
                      salary.id.toString(),
                      data,
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          salary == null
                              ? 'Salary structure added successfully'
                              : 'Salary structure updated successfully',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSalary(SalaryMaster salary) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Salary Structure'),
        content: Text(
          'Are you sure you want to delete salary structure for ${salary.gradeName}${salary.user != null ? ' (${salary.user!.name})' : ''}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    // Note: Delete endpoint not in API reference, so we'll skip it
    // if (confirmed == true) {
    //   try {
    //     final apiService = ApiService();
    //     await apiService.deleteSalaryMaster(salary.id.toString());
    //     if (mounted) {
    //       _loadData();
    //       ScaffoldMessenger.of(context).showSnackBar(
    //         const SnackBar(
    //           content: Text('Salary structure deleted successfully'),
    //           backgroundColor: Colors.green,
    //         ),
    //       );
    //     }
    //   } catch (e) {
    //     if (mounted) {
    //       ScaffoldMessenger.of(context).showSnackBar(
    //         SnackBar(
    //           content: Text('Error: ${e.toString()}'),
    //           backgroundColor: Colors.red,
    //         ),
    //       );
    //     }
    //   }
    // }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Salary Structures')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: _salaries.isEmpty
                  ? const Center(child: Text('No salary structures'))
                  : ListView.builder(
                      itemCount: _salaries.length,
                      itemBuilder: (context, index) {
                        final salary = _salaries[index];
                        final isUserSpecific = salary.userId != null;
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            title: Row(
                              children: [
                                Text(salary.gradeName),
                                if (isUserSpecific) ...[
                                  const SizedBox(width: 8),
                                  Chip(
                                    label: Text(
                                      salary.user?.name ??
                                          'User #${salary.userId}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    backgroundColor: Colors.blue.shade100,
                                    padding: EdgeInsets.zero,
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              'Basic: ${NumberFormat.currency(symbol: 'Rs.').format(salary.basic)} | Total: ${NumberFormat.currency(symbol: 'Rs.').format(salary.basic + salary.totalAllowances)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Chip(
                                  label: Text(
                                    salary.isActive ? 'ACTIVE' : 'INACTIVE',
                                  ),
                                  backgroundColor: salary.isActive
                                      ? Colors.green
                                      : Colors.grey,
                                  labelStyle: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () =>
                                      _showAddEditDialog(salary: salary),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
