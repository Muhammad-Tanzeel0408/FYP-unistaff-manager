import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/designation.dart';
import '../../widgets/custom_text_field.dart';

class DesignationsScreen extends StatefulWidget {
  const DesignationsScreen({super.key});

  @override
  State<DesignationsScreen> createState() => _DesignationsScreenState();
}

class _DesignationsScreenState extends State<DesignationsScreen> {
  bool _isLoading = true;
  List<Designation> _designations = [];

  @override
  void initState() {
    super.initState();
    _loadDesignations();
  }

  Future<void> _loadDesignations() async {
    try {
      final apiService = ApiService();
      final designations = await apiService.getDesignations();
      setState(() {
        _designations = designations;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading designations: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showAddEditDialog({Designation? designation}) async {
    final nameController =
        TextEditingController(text: designation?.name ?? '');
    final scaleController =
        TextEditingController(text: designation?.scale ?? '');
    String? selectedStatus = designation?.status ?? 'Active';

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
        title: Text(designation == null ? 'Add Designation' : 'Edit Designation'),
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
                label: 'Scale (e.g., BPS-21)',
                controller: scaleController,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Status',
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

              try {
                  final apiService = ApiService();
                  final data = {
                    'name': nameController.text.trim(),
                    'scale': scaleController.text.trim().isEmpty
                        ? null
                        : scaleController.text.trim(),
                    'status': selectedStatus,
                  };

                if (designation == null) {
                  await apiService.createDesignation(data);
                } else {
                  await apiService.updateDesignation(designation.id, data);
                }

                if (context.mounted) {
                  Navigator.pop(context);
                  _loadDesignations();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(designation == null
                          ? 'Designation added successfully'
                          : 'Designation updated successfully'),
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

  Future<void> _deleteDesignation(Designation designation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Designation'),
        content: Text('Are you sure you want to delete ${designation.name}?'),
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
        await apiService.deleteDesignation(designation.id);
        if (mounted) {
          _loadDesignations();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Designation deleted successfully'),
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
        title: const Text('Manage Designations'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDesignations,
              child: _designations.isEmpty
                  ? const Center(child: Text('No designations'))
                  : ListView.builder(
                      itemCount: _designations.length,
                      itemBuilder: (context, index) {
                        final designation = _designations[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: ListTile(
                            title: Text(designation.name),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => _showAddEditDialog(
                                      designation: designation),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                  onPressed: () =>
                                      _deleteDesignation(designation),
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

