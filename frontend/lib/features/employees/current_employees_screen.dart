import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/api_service.dart';
import '../../models/today_status.dart';

// Provider for the current employees data
final currentEmployeesProvider = StateNotifierProvider<CurrentEmployeesNotifier, AsyncValue<TodayStatusResponse>>((ref) {
  return CurrentEmployeesNotifier();
});

class CurrentEmployeesNotifier extends StateNotifier<AsyncValue<TodayStatusResponse>> {
  CurrentEmployeesNotifier() : super(const AsyncValue.loading());

  final ApiService _apiService = ApiService();

  Future<void> fetchTodayStatus() async {
    try {
      state = const AsyncValue.loading();
      final response = await _apiService.getTodayStatus();
      state = AsyncValue.data(response);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
}

class CurrentEmployeesScreen extends ConsumerStatefulWidget {
  const CurrentEmployeesScreen({super.key});

  @override
  ConsumerState<CurrentEmployeesScreen> createState() => _CurrentEmployeesScreenState();
}

class _CurrentEmployeesScreenState extends ConsumerState<CurrentEmployeesScreen> {
  int? selectedDepartmentId;
  int? selectedEmployeeId;
  
  @override
  void initState() {
    super.initState();
    // Fetch data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(currentEmployeesProvider.notifier).fetchTodayStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final todayStatusAsync = ref.watch(currentEmployeesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Current Employees'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(currentEmployeesProvider.notifier).fetchTodayStatus();
            },
          ),
        ],
      ),
      body: todayStatusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.read(currentEmployeesProvider.notifier).fetchTodayStatus();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (todayStatus) => _buildContent(todayStatus),
      ),
    );
  }

  Widget _buildContent(TodayStatusResponse todayStatus) {
    final filteredEmployees = _getFilteredEmployees(todayStatus);
    
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          _buildSummaryCards(todayStatus.summary),
          const SizedBox(height: 24),
          
          // Filters
          _buildFilters(todayStatus),
          const SizedBox(height: 16),
          
          // Employee List
          Expanded(
            child: _buildEmployeeList(filteredEmployees),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(StatusSummary summary) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Total',
            summary.totalEmployees.toString(),
            Colors.blue,
            Icons.people,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'Present',
            summary.employeesPresent.toString(),
            Colors.green,
            Icons.check_circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'On Leave',
            summary.employeesOnLeave.toString(),
            Colors.orange,
            Icons.event_busy,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, IconData icon) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(TodayStatusResponse todayStatus) {
    final departments = todayStatus.departmentWise;
    
    return Row(
      children: [
        // Department Dropdown
        Expanded(
          child: DropdownButtonFormField<int?>(
            decoration: const InputDecoration(
              labelText: 'Department',
              border: OutlineInputBorder(),
            ),
            initialValue: selectedDepartmentId,
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All Departments'),
              ),
              ...departments.map((dept) => DropdownMenuItem<int?>(
                value: dept.departmentId,
                child: Text(dept.departmentName),
              )),
            ],
            onChanged: (value) {
              setState(() {
                selectedDepartmentId = value;
                selectedEmployeeId = null; // Reset employee filter
              });
            },
          ),
        ),
        const SizedBox(width: 12),
        
        // Employee Dropdown
        Expanded(
          child: DropdownButtonFormField<int?>(
            decoration: const InputDecoration(
              labelText: 'Employee',
              border: OutlineInputBorder(),
            ),
            initialValue: selectedEmployeeId,
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('All Employees'),
              ),
              ..._getEmployeesForDropdown(todayStatus).map((emp) => DropdownMenuItem<int?>(
                value: emp.id,
                child: Text(emp.name),
              )),
            ],
            onChanged: (value) {
              setState(() {
                selectedEmployeeId = value;
              });
            },
          ),
        ),
      ],
    );
  }

  List<EmployeeStatus> _getEmployeesForDropdown(TodayStatusResponse todayStatus) {
    if (selectedDepartmentId == null) {
      return todayStatus.allEmployees;
    }
    
    final department = todayStatus.departmentWise.firstWhere(
      (dept) => dept.departmentId == selectedDepartmentId,
      orElse: () => todayStatus.departmentWise.first,
    );
    
    return department.employees;
  }

  List<EmployeeStatus> _getFilteredEmployees(TodayStatusResponse todayStatus) {
    List<EmployeeStatus> employees = todayStatus.allEmployees;
    
    // Filter by department
    if (selectedDepartmentId != null) {
      employees = employees.where((emp) => emp.department.id == selectedDepartmentId).toList();
    }
    
    // Filter by specific employee
    if (selectedEmployeeId != null) {
      employees = employees.where((emp) => emp.id == selectedEmployeeId).toList();
    }
    
    return employees;
  }

  Widget _buildEmployeeList(List<EmployeeStatus> employees) {
    if (employees.isEmpty) {
      return const Center(
        child: Text(
          'No employees found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      itemCount: employees.length,
      itemBuilder: (context, index) {
        final employee = employees[index];
        return _buildEmployeeCard(employee);
      },
    );
  }

  Widget _buildEmployeeCard(EmployeeStatus employee) {
    final isPresent = employee.status == 'Present';
    final statusColor = isPresent ? Colors.green : Colors.orange;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.1),
          child: Icon(
            isPresent ? Icons.check : Icons.event_busy,
            color: statusColor,
          ),
        ),
        title: Text(
          employee.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${employee.designation.name} • ${employee.department.name}'),
            Text(employee.email),
            if (employee.leaveDetails != null) ...[
              const SizedBox(height: 4),
              Text(
                '${employee.leaveDetails!.leaveType} - ${employee.leaveDetails!.reason}',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: statusColor),
          ),
          child: Text(
            employee.status,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        isThreeLine: employee.leaveDetails != null,
      ),
    );
  }
}