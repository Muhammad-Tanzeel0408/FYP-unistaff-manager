import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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

  // Search/filter
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedDepartmentId;
  String? _selectedDesignationId;
  List<Employee> get _filteredEmployees {
    return _employees.where((emp) {
      final matchesSearch = _searchQuery.isEmpty ||
          emp.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          emp.email.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesDept = _selectedDepartmentId == null || _selectedDepartmentId == '' || emp.departmentId == _selectedDepartmentId;
      final matchesDesig = _selectedDesignationId == null || _selectedDesignationId == '' || emp.designationId == _selectedDesignationId;
      return matchesSearch && matchesDept && matchesDesig;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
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
    final fatherNameController = TextEditingController(
      text: employee?.fatherName ?? '',
    );
    final mobileController = TextEditingController(
      text: employee?.mobileNumber ?? '',
    );
    final addressController = TextEditingController(
      text: employee?.address ?? '',
    );
    final domicileController = TextEditingController(
      text: employee?.domicile ?? '',
    );
    final cnicController = TextEditingController(text: employee?.cnic ?? '');
    final passwordController = TextEditingController();
    String? selectedDeptId = employee?.departmentId;
    String? selectedDesigId = employee?.designationId;
    String? selectedGender = employee?.gender;
    String? selectedStatus = employee?.employeeStatus ?? 'Active';
    String selectedRole = employee?.role ?? 'Teacher';

    // Image handling
    XFile? selectedImageXFile;
    String? existingImageUrl = employee?.profileImage;
    bool imageRemoved = false;
    bool isSaving = false;

    Future<void> pickImage(StateSetter setDialogState) async {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image != null) {
        setDialogState(() {
          selectedImageXFile = image;
          imageRemoved = false;
        });
      }
    }

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(employee == null ? 'Add Employee' : 'Edit Employee'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Profile Image Picker
                GestureDetector(
                  onTap: () => pickImage(setDialogState),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey[300],
                        backgroundImage: selectedImageXFile != null
                            ? NetworkImage(selectedImageXFile!.path)
                            : (existingImageUrl != null && !imageRemoved
                                  ? NetworkImage(existingImageUrl)
                                  : null),
                        child:
                            (selectedImageXFile == null &&
                                (existingImageUrl == null || imageRemoved))
                            ? Icon(
                                Icons.person,
                                size: 50,
                                color: Colors.grey[600],
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (selectedImageXFile != null ||
                    (existingImageUrl != null && !imageRemoved))
                  TextButton.icon(
                    onPressed: () {
                      setDialogState(() {
                        selectedImageXFile = null;
                        imageRemoved = true;
                      });
                    },
                    icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                    label: const Text(
                      'Remove Image',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 16),
                CustomTextField(label: 'Name', controller: nameController),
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
                    DropdownMenuItem(
                      value: 'Inactive',
                      child: Text('Inactive'),
                    ),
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
                    DropdownMenuItem(value: 'Teacher', child: Text('Teacher')),
                    DropdownMenuItem(
                      value: 'DirectorAccounts',
                      child: Text('Director Accounts'),
                    ),
                    DropdownMenuItem(value: 'HOD', child: Text('HOD')),
                    DropdownMenuItem(value: 'IC', child: Text('IC')),
                    DropdownMenuItem(value: 'VC', child: Text('VC')),
                    DropdownMenuItem(value: 'HR', child: Text('HR')),
                    DropdownMenuItem(
                      value: 'Registrar',
                      child: Text('Registrar'),
                    ),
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
              onPressed: isSaving ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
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

                      setDialogState(() => isSaving = true);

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
                          'departmentId': selectedDeptId != null
                              ? int.tryParse(selectedDeptId!)
                              : null,
                          'designationId': selectedDesigId != null
                              ? int.tryParse(selectedDesigId!)
                              : null,
                          'employeeStatus': selectedStatus,
                          'role': selectedRole,
                          if (employee == null && passwordController.text.isNotEmpty)
                            'password': passwordController.text,
                        };

                        if (employee == null) {
                          await apiService.createUser(
                            data: data,
                            profileImage: selectedImageXFile,
                          );
                        } else {
                          await apiService.updateUser(
                            id: employee.id,
                            data: data,
                            profileImage: selectedImageXFile,
                          );
                        }

                        if (context.mounted) {
                          Navigator.pop(context);
                          _loadData();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                employee == null
                                    ? 'Employee added successfully'
                                    : 'Employee updated successfully',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isSaving = false);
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
              child: isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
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
      appBar: AppBar(title: const Text('Manage Employees')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      children: [
                        // Search bar
                        TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            labelText: 'Search by name or email',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // Department dropdown
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedDepartmentId,
                                decoration: const InputDecoration(
                                  labelText: 'Department',
                                  border: OutlineInputBorder(),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: null,
                                    child: Text('All Departments'),
                                  ),
                                  ..._departments.map((dept) => DropdownMenuItem<String>(
                                        value: dept.id,
                                        child: Text(dept.name),
                                      )),
                                ],
                                onChanged: (val) {
                                  setState(() => _selectedDepartmentId = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Designation dropdown
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedDesignationId,
                                decoration: const InputDecoration(
                                  labelText: 'Designation',
                                  border: OutlineInputBorder(),
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: null,
                                    child: Text('All Designations'),
                                  ),
                                  ..._designations.map((desig) => DropdownMenuItem<String>(
                                        value: desig.id,
                                        child: Text(desig.name),
                                      )),
                                ],
                                onChanged: (val) {
                                  setState(() => _selectedDesignationId = val);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _filteredEmployees.isEmpty
                        ? const Center(child: Text('No employees'))
                        : ListView.builder(
                            itemCount: _filteredEmployees.length,
                            itemBuilder: (context, index) {
                              final employee = _filteredEmployees[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    radius: 25,
                                    backgroundColor: Colors.grey[300],
                                    backgroundImage:
                                        employee.profileImage != null
                                        ? NetworkImage(employee.profileImage!)
                                        : null,
                                    child: employee.profileImage == null
                                        ? Text(
                                            employee.name.isNotEmpty
                                                ? employee.name[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                        : null,
                                  ),
                                  title: Text(employee.name),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(employee.email),
                                      if (employee.departmentName != null)
                                        Text(
                                          'Dept: ${employee.departmentName}',
                                        ),
                                      if (employee.designationName != null)
                                        Text(
                                          'Designation: ${employee.designationName}',
                                        ),
                                      Text('Role: ${employee.role}'),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _showAddEditDialog(
                                          employee: employee,
                                        ),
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
