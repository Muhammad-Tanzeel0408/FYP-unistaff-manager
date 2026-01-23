import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/allowance.dart';
import '../../widgets/custom_text_field.dart';

class AllowancesScreen extends StatefulWidget {
  const AllowancesScreen({super.key});

  @override
  State<AllowancesScreen> createState() => _AllowancesScreenState();
}

class _AllowancesScreenState extends State<AllowancesScreen> {
  bool _isLoading = true;
  List<Allowance> _allowances = [];

  @override
  void initState() {
    super.initState();
    _loadAllowances();
  }

  Future<void> _loadAllowances() async {
    try {
      final apiService = ApiService();
      final allowances = await apiService.getAllowances();
      setState(() {
        _allowances = allowances;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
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

  Future<void> _showAddEditDialog({Allowance? allowance}) async {
    final nameController = TextEditingController(text: allowance?.name ?? '');
    final amountController = TextEditingController(
      text: allowance?.amount.toString() ?? '',
    );
    final salaryStructureIdController = TextEditingController(
      text: allowance?.salaryStructureId.toString() ?? '',
    );
    bool isPercentage = allowance?.isPercentage ?? false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(allowance == null ? 'Add Allowance' : 'Edit Allowance'),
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
                  label: 'Amount',
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 16),
                if (allowance == null) ...[
                  CustomTextField(
                    label: 'Salary Structure ID',
                    controller: salaryStructureIdController,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                ],
                SwitchListTile(
                  title: const Text('Is Percentage'),
                  subtitle: Text(isPercentage 
                      ? 'Amount is a percentage of base salary' 
                      : 'Amount is a fixed value'),
                  value: isPercentage,
                  onChanged: (value) {
                    setDialogState(() => isPercentage = value);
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
                if (nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Name is required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (amountController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Amount is required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final amount = double.tryParse(amountController.text);
                if (amount == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid amount'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (allowance == null && salaryStructureIdController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Salary Structure ID is required'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final apiService = ApiService();

                  if (allowance == null) {
                    final salaryStructureId = int.tryParse(salaryStructureIdController.text);
                    if (salaryStructureId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Invalid Salary Structure ID'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    final data = {
                      'salaryStructureId': salaryStructureId,
                      'name': nameController.text.trim(),
                      'amount': amount,
                      'isPercentage': isPercentage,
                    };
                    await apiService.createAllowance(data);
                  } else {
                    final data = {
                      'name': nameController.text.trim(),
                      'amount': amount,
                      'isPercentage': isPercentage,
                    };
                    await apiService.updateAllowance(allowance.id.toString(), data);
                  }

                  if (context.mounted) {
                    Navigator.pop(context);
                    _loadAllowances();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(allowance == null
                            ? 'Allowance added successfully'
                            : 'Allowance updated successfully'),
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

  Future<void> _deleteAllowance(Allowance allowance) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Allowance'),
        content: Text('Are you sure you want to delete ${allowance.name}?'),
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
        await apiService.deleteAllowance(allowance.id.toString());
        if (mounted) {
          _loadAllowances();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allowance deleted successfully'),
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
        title: const Text('Manage Allowances'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAllowances,
              child: _allowances.isEmpty
                  ? const Center(child: Text('No allowances'))
                  : ListView.builder(
                      itemCount: _allowances.length,
                      itemBuilder: (context, index) {
                        final allowance = _allowances[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            title: Text(allowance.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  allowance.isPercentage
                                      ? '${allowance.amount}% of base salary'
                                      : 'Rs. ${allowance.amount.toStringAsFixed(2)}',
                                ),
                                if (allowance.salaryStructure != null)
                                  Text(
                                    'Grade: ${allowance.salaryStructure!.gradeName}',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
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
                                      _showAddEditDialog(allowance: allowance),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                  onPressed: () => _deleteAllowance(allowance),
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
