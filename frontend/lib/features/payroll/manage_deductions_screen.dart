import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/salary_deduction.dart';
import '../../widgets/custom_text_field.dart';

class ManageDeductionsScreen extends StatefulWidget {
  const ManageDeductionsScreen({super.key});

  @override
  State<ManageDeductionsScreen> createState() => _ManageDeductionsScreenState();
}

class _ManageDeductionsScreenState extends State<ManageDeductionsScreen> {
  bool _isLoading = true;
  List<SalaryDeduction> _deductions = [];

  // Deduction types
  static const List<String> _deductionTypes = ['Tax', 'ProvidentFund', 'Other'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final apiService = ApiService();
      final deductions = await apiService.getSalaryDeductions();
      setState(() {
        _deductions = deductions;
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

  Future<void> _showAddEditDialog({SalaryDeduction? deduction}) async {
    final nameController = TextEditingController(text: deduction?.name ?? '');
    final amountController = TextEditingController(
      text: deduction?.amount.toString() ?? '',
    );
    String selectedType = deduction?.type ?? 'Other';
    bool isPercentage = deduction?.isPercentage ?? false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(deduction == null ? 'Add Deduction' : 'Edit Deduction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Deduction Type Dropdown
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Deduction Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _deductionTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(_getTypeDisplayName(type)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() => selectedType = value ?? 'Other');
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Name',
                  controller: nameController,
                  hint: 'e.g., Income Tax, GPF',
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Amount',
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  hint: isPercentage ? 'Percentage value' : 'Fixed amount',
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Percentage Based'),
                  subtitle: Text(
                    isPercentage
                        ? 'Calculated as % of basic salary'
                        : 'Fixed amount deduction',
                  ),
                  value: isPercentage,
                  onChanged: (value) {
                    setDialogState(() => isPercentage = value ?? false);
                  },
                  contentPadding: EdgeInsets.zero,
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
                if (nameController.text.isEmpty ||
                    amountController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Name and amount are required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final amount = double.tryParse(amountController.text);
                if (amount == null || amount < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid amount'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final apiService = ApiService();
                  final data = {
                    'type': selectedType,
                    'name': nameController.text.trim(),
                    'amount': amount,
                    'isPercentage': isPercentage,
                  };

                  if (deduction == null) {
                    await apiService.createSalaryDeduction(data);
                  } else {
                    await apiService.updateSalaryDeduction(
                      deduction.id.toString(),
                      data,
                    );
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          deduction == null
                              ? 'Deduction added successfully'
                              : 'Deduction updated successfully',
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

  Future<void> _deleteDeduction(SalaryDeduction deduction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Deduction'),
        content: Text('Are you sure you want to delete "${deduction.name}"?'),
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
        await apiService.deleteSalaryDeduction(deduction.id.toString());
        if (mounted) {
          _loadData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Deduction deleted successfully'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Deductions')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: _deductions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.money_off_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No deductions found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap + to add a new deduction',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _deductions.length,
                      itemBuilder: (context, index) {
                        final deduction = _deductions[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _getTypeColor(
                                deduction.type,
                              ).withOpacity(0.1),
                              child: Icon(
                                _getTypeIcon(deduction.type),
                                color: _getTypeColor(deduction.type),
                              ),
                            ),
                            title: Text(
                              deduction.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  deduction.isPercentage
                                      ? '${deduction.amount}% of basic salary'
                                      : 'Rs. ${deduction.amount.toStringAsFixed(2)}',
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getTypeColor(
                                      deduction.type,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _getTypeDisplayName(deduction.type),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _getTypeColor(deduction.type),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () =>
                                      _showAddEditDialog(deduction: deduction),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _deleteDeduction(deduction),
                                ),
                              ],
                            ),
                            isThreeLine: true,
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
}
