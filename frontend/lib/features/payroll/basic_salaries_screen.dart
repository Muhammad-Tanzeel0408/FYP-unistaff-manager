import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/department.dart';
import '../../models/salary_master.dart';
import '../../widgets/custom_text_field.dart';

class BasicSalariesScreen extends StatefulWidget {
  const BasicSalariesScreen({super.key});

  @override
  State<BasicSalariesScreen> createState() => _BasicSalariesScreenState();
}

class _BasicSalariesScreenState extends State<BasicSalariesScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<Department> _departments = [];
  List<SalaryMaster> _salaryMasters = [];
  List<SalaryMaster> _filteredGrades = [];

  Department? _selectedDepartment;
  SalaryMaster? _selectedGrade;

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
        apiService.getSalaryMasters(),
      ]);

      final selectedDeptId = _selectedDepartment?.id;
      final selectedGradeId = _selectedGrade?.id;

      setState(() {
        _departments = results[0] as List<Department>;
        _salaryMasters = results[1] as List<SalaryMaster>;
        _filteredGrades = _salaryMasters;
        _isLoading = false;

        // Restore selections by ID after reload
        if (selectedDeptId != null) {
          _selectedDepartment = _departments.cast<Department?>().firstWhere(
            (d) => d?.id == selectedDeptId,
            orElse: () => null,
          );
        }
        if (selectedGradeId != null) {
          _selectedGrade = _salaryMasters.cast<SalaryMaster?>().firstWhere(
            (g) => g?.id == selectedGradeId,
            orElse: () => null,
          );
        }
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
      _selectedGrade = null;
      _clearForm();

      // Filter grades based on department type if needed
      // For now, show all grades regardless of department
      _filteredGrades = _salaryMasters;
    });
  }

  void _onGradeChanged(SalaryMaster? grade) {
    setState(() {
      _selectedGrade = grade;
      if (grade != null) {
        _basicController.text = grade.basic.toStringAsFixed(2);
        _isActive = grade.isActive;
      } else {
        _clearForm();
      }
    });
  }

  void _clearForm() {
    _basicController.clear();
    _isActive = true;
  }

  Future<void> _saveChanges() async {
    if (_selectedGrade == null) return;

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
      final data = {
        'gradeId': _selectedGrade!.gradeId,
        'userId': _selectedGrade!.userId,
        'basic': basic,
        'effectiveAt': _selectedGrade!.effectiveAt.toIso8601String(),
        'isActive': _isActive,
      };

      await apiService.updateSalaryMaster(_selectedGrade!.id.toString(), data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Basic salary updated successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Reload data to refresh the list
        await _loadData();

        // Update form with new values from reloaded data
        if (_selectedGrade != null) {
          _basicController.text = _selectedGrade!.basic.toStringAsFixed(2);
          _isActive = _selectedGrade!.isActive;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating salary: ${e.toString()}'),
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
                            'Select Grade',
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

                          // Grade Dropdown
                          DropdownButtonFormField<SalaryMaster>(
                            value: _selectedGrade,
                            decoration: const InputDecoration(
                              labelText: 'Grade / Scale',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.grade),
                            ),
                            items: [
                              const DropdownMenuItem<SalaryMaster>(
                                value: null,
                                child: Text('Select a Grade'),
                              ),
                              ..._filteredGrades.map(
                                (grade) => DropdownMenuItem(
                                  value: grade,
                                  child: Text(grade.gradeName),
                                ),
                              ),
                            ],
                            onChanged: _onGradeChanged,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Grade Details Card
                  if (_selectedGrade != null) ...[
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
                                  'Grade Details',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Chip(
                                  label: Text(
                                    _selectedGrade!.isActive
                                        ? 'Active'
                                        : 'Inactive',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: _selectedGrade!.isActive
                                      ? Colors.green
                                      : Colors.grey,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Info Grid
                            _buildInfoRow('Grade', _selectedGrade!.gradeName),
                            _buildInfoRow(
                              'Effective From',
                              DateFormat(
                                'dd MMM yyyy',
                              ).format(_selectedGrade!.effectiveAt),
                            ),
                            _buildInfoRow(
                              'Total Allowances',
                              'Rs. ${_selectedGrade!.totalAllowances.toStringAsFixed(2)}',
                            ),
                            if (_selectedGrade!.allowances != null &&
                                _selectedGrade!.allowances!.isNotEmpty) ...[
                              const Divider(height: 24),
                              const Text(
                                'Allowances Breakdown:',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._selectedGrade!.allowances!.map(
                                (allowance) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '  • ${allowance.name}',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        allowance.isPercentage
                                            ? '${allowance.amount}%'
                                            : 'Rs. ${allowance.amount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Edit Form Card
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Edit Basic Salary',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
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
                            ),

                            const SizedBox(height: 16),

                            // Deductions Info Note
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.orange.shade200,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    color: Colors.orange.shade700,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Deductions are managed separately and applied during salary slip generation.',
                                      style: TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Active Switch
                            SwitchListTile(
                              title: const Text('Active Status'),
                              subtitle: Text(
                                _isActive
                                    ? 'This grade is currently active'
                                    : 'This grade is currently inactive',
                              ),
                              value: _isActive,
                              onChanged: (value) {
                                setState(() => _isActive = value);
                              },
                              contentPadding: EdgeInsets.zero,
                            ),

                            const SizedBox(height: 24),

                            // Calculated Net Pay Preview
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Estimated Gross Pay:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Rs. ${_calculateGrossPay().toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: Colors.blue.shade700,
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
                                    : const Text(
                                        'Save Changes',
                                        style: TextStyle(fontSize: 16),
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
                                'Select a grade to view and edit basic salary',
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  double _calculateGrossPay() {
    final basic = double.tryParse(_basicController.text) ?? 0;
    final allowances = _selectedGrade?.totalAllowances ?? 0;
    return basic + allowances;
  }
}
