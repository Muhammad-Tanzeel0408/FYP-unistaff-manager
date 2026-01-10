import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/salary.dart';
import '../../models/employee.dart';
import '../../widgets/custom_text_field.dart';

class ManageSalariesScreen extends StatefulWidget {
  const ManageSalariesScreen({super.key});

  @override
  State<ManageSalariesScreen> createState() => _ManageSalariesScreenState();
}

class _ManageSalariesScreenState extends State<ManageSalariesScreen> {
  bool _isLoading = true;
  List<Salary> _salaries = [];
  List<Employee> _employees = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final salaries = await apiService.getSalaries();
      final employees = await apiService.getEmployees();
      setState(() {
        _salaries = salaries;
        _employees = employees;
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

  Future<void> _showAddEditDialog({Salary? salary}) async {
    final basicSalaryController = TextEditingController(
        text: salary?.basicSalary.toString() ?? '');
    final allowancesController =
        TextEditingController(text: salary?.allowances?.toString() ?? '');
    final deductionsController =
        TextEditingController(text: salary?.deductions?.toString() ?? '');
    String? selectedEmployeeId = salary?.employeeId;
    String selectedMonth = salary?.month ?? DateTime.now().month.toString();
    int selectedYear = salary?.year ?? DateTime.now().year;

    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(salary == null ? 'Add Salary' : 'Edit Salary'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedEmployeeId,
                  decoration: const InputDecoration(
                    labelText: 'Employee',
                    border: OutlineInputBorder(),
                  ),
                  items: _employees.map((emp) {
                    return DropdownMenuItem(
                      value: emp.id,
                      child: Text(emp.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedEmployeeId = value);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedMonth,
                  decoration: const InputDecoration(
                    labelText: 'Month',
                    border: OutlineInputBorder(),
                  ),
                  items: months.asMap().entries.map((entry) {
                    return DropdownMenuItem(
                      value: (entry.key + 1).toString(),
                      child: Text(entry.value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedMonth = value!);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: selectedYear,
                  decoration: const InputDecoration(
                    labelText: 'Year',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(5, (index) {
                    final year = DateTime.now().year - 2 + index;
                    return DropdownMenuItem(
                      value: year,
                      child: Text(year.toString()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedYear = value!);
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Basic Salary',
                  controller: basicSalaryController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Allowances (optional)',
                  controller: allowancesController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Deductions (optional)',
                  controller: deductionsController,
                  keyboardType: TextInputType.number,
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
                if (selectedEmployeeId == null ||
                    basicSalaryController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Employee and basic salary are required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final apiService = ApiService();
                  final basicSalary = double.tryParse(basicSalaryController.text);
                  final allowances = allowancesController.text.isEmpty
                      ? null
                      : double.tryParse(allowancesController.text);
                  final deductions = deductionsController.text.isEmpty
                      ? null
                      : double.tryParse(deductionsController.text);

                  if (basicSalary == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Invalid basic salary'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final data = {
                    'employeeId': selectedEmployeeId,
                    'basicSalary': basicSalary,
                    'allowances': allowances,
                    'deductions': deductions,
                    'month': months[int.parse(selectedMonth) - 1],
                    'year': selectedYear,
                  };

                  if (salary == null) {
                    await apiService.createSalary(data);
                  } else {
                    await apiService.updateSalary(salary.id, data);
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(salary == null
                            ? 'Salary added successfully'
                            : 'Salary updated successfully'),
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

  Future<void> _deleteSalary(Salary salary) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Salary'),
        content: Text(
            'Are you sure you want to delete salary for ${salary.employeeName}?'),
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

    if (confirmed == true) {
      try {
        final apiService = ApiService();
        await apiService.deleteSalary(salary.id);
        if (mounted) {
          _loadData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Salary deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Salaries'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: _salaries.isEmpty
                  ? const Center(child: Text('No salary records'))
                  : ListView.builder(
                      itemCount: _salaries.length,
                      itemBuilder: (context, index) {
                        final salary = _salaries[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            title: Text(salary.employeeName),
                            subtitle: Text(
                                '${salary.month} ${salary.year} - ${NumberFormat.currency(symbol: '₹').format(salary.netSalary)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Chip(
                                  label: Text(salary.status.toUpperCase()),
                                  backgroundColor: salary.status == 'paid'
                                      ? Colors.green
                                      : Colors.orange,
                                  labelStyle:
                                      const TextStyle(color: Colors.white),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () =>
                                      _showAddEditDialog(salary: salary),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                  onPressed: () => _deleteSalary(salary),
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

