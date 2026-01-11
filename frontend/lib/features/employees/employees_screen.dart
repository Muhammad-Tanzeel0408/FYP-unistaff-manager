import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/employee.dart';
import '../../models/department.dart';
import '../../models/designation.dart';
import '../../widgets/custom_text_field.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  bool _isLoading = true;
  List<Employee> _employees = [];
  List<Department> _departments = [];
  List<Designation> _designations = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final employees = await apiService.getUsers();
      final departments = await apiService.getDepartments();
      final designations = await apiService.getDesignations();
      setState(() {
        _employees = employees;
        _departments = departments;
        _designations = designations;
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

  Future<void> _showAddEditDialog({Employee? employee}) async {
    final nameController = TextEditingController(text: employee?.name ?? '');
    final emailController = TextEditingController(text: employee?.email ?? '');
    final fatherNameController = TextEditingController(text: employee?.fatherName ?? '');
    final mobileController = TextEditingController(text: employee?.mobileNumber ?? '');
    final addressController = TextEditingController(text: employee?.address ?? '');
    final domicileController = TextEditingController(text: employee?.domicile ?? '');
    final cnicController = TextEditingController(text: employee?.cnic ?? '');
    final passwordController = TextEditingController();
    String? selectedDeptId = employee?.departmentId;
    String? selectedDesigId = employee?.designationId;
    String? selectedGender = employee?.gender;
    String? selectedStatus = employee?.employeeStatus ?? 'Active';
    String selectedRole = employee?.role ?? 'USER';

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(employee == null ? 'Add Employee' : 'Edit Employee'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  label: 'Name',
                  controller: nameController,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Email',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Father Name',
                  controller: fatherNameController,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Gender',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Male', child: Text('Male')),
                    DropdownMenuItem(value: 'Female', child: Text('Female')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (value) {
                    setDialogState(() => selectedGender = value);
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Mobile Number',
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Address',
                  controller: addressController,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Domicile',
                  controller: domicileController,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'CNIC',
                  controller: cnicController,
                  keyboardType: TextInputType.text,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedDeptId,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(),
                  ),
                  items: _departments.map((dept) {
                    return DropdownMenuItem(
                      value: dept.id,
                      child: Text(dept.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedDeptId = value);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedDesigId,
                  decoration: const InputDecoration(
                    labelText: 'Designation',
                    border: OutlineInputBorder(),
                  ),
                  items: _designations.map((desig) {
                    return DropdownMenuItem(
                      value: desig.id,
                      child: Text(desig.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedDesigId = value);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'Employee Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Active', child: Text('Active')),
                    DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                  ],
                  onChanged: (value) {
                    setDialogState(() => selectedStatus = value);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'USER', child: Text('User')),
                    DropdownMenuItem(value: 'HR', child: Text('HR')),
                    DropdownMenuItem(value: 'HOD', child: Text('HOD')),
                    DropdownMenuItem(value: 'IC', child: Text('IC')),
                    DropdownMenuItem(value: 'VC', child: Text('VC')),
                    DropdownMenuItem(value: 'Registrar', child: Text('Registrar')),
                    DropdownMenuItem(value: 'DIRECTOR_ACCOUNTS', child: Text('Director Accounts')),
                    DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                  ],
                  onChanged: (value) {
                    setDialogState(() => selectedRole = value!);
                  },
                ),
                if (employee == null) ...[
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Password',
                    controller: passwordController,
                    obscureText: true,
                  ),
                ],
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
                if (nameController.text.isEmpty ||
                    emailController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Name and email are required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final apiService = ApiService();
                  final data = {
                    'name': nameController.text.trim(),
                    'email': emailController.text.trim(),
                    'fatherName': fatherNameController.text.trim().isEmpty
                        ? null
                        : fatherNameController.text.trim(),
                    'gender': selectedGender,
                    'mobileNumber': mobileController.text.trim().isEmpty
                        ? null
                        : mobileController.text.trim(),
                    'address': addressController.text.trim().isEmpty
                        ? null
                        : addressController.text.trim(),
                    'domicile': domicileController.text.trim().isEmpty
                        ? null
                        : domicileController.text.trim(),
                    'cnic': cnicController.text.trim().isEmpty
                        ? null
                        : cnicController.text.trim(),
                    'departmentId': selectedDeptId != null ? int.tryParse(selectedDeptId!) : null,
                    'designationId': selectedDesigId != null ? int.tryParse(selectedDesigId!) : null,
                    'employeeStatus': selectedStatus,
                    'role': selectedRole,
                    if (employee == null && passwordController.text.isNotEmpty)
                      'password': passwordController.text,
                  };

                  if (employee == null) {
                    await apiService.createUser(data);
                  } else {
                    await apiService.updateUser(
                      id: employee.id,
                      data: data,
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(employee == null
                            ? 'Employee added successfully'
                            : 'Employee updated successfully'),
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

  Future<void> _deleteEmployee(Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Employee'),
        content: Text('Are you sure you want to delete ${employee.name}?'),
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
        await apiService.deleteUser(employee.id);
        if (mounted) {
          _loadData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Employee deleted successfully'),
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
        title: const Text('Manage Employees'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: Column(
                children: [
                  Expanded(
                    child: _employees.isEmpty
                        ? const Center(child: Text('No employees'))
                        : ListView.builder(
                            itemCount: _employees.length,
                            itemBuilder: (context, index) {
                              final employee = _employees[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  title: Text(employee.name),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(employee.email),
                                      if (employee.departmentName != null)
                                        Text('Dept: ${employee.departmentName}'),
                                      if (employee.designationName != null)
                                        Text('Designation: ${employee.designationName}'),
                                      Text('Role: ${employee.role}'),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _showAddEditDialog(employee: employee),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () =>
                                            _deleteEmployee(employee),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

