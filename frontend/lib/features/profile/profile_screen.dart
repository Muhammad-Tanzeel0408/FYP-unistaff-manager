import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/models/user.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isLoading = true;
  dynamic _profileData;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final apiService = ApiService();
      final User profile = await apiService.getProfile();
      setState(() {
        _profileData = profile;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Theme.of(context).primaryColor,
                          backgroundImage: (_profileData?.profileImagePath ?? user?.profileImagePath) != null
                              ? NetworkImage(_profileData?.profileImagePath ?? user?.profileImagePath)
                              : null,
                          child: (_profileData?.profileImagePath ?? user?.profileImagePath) == null
                              ? Text(
                                  (user?.name ?? 'U')[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 40,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildInfoRow('Name', _profileData?.name ?? user?.name ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Email', _profileData?.email ?? user?.email ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Role', _profileData?.role ?? user?.role ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Address', _profileData?.address ?? user?.address ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Father Name', _profileData?.fatherName ?? user?.fatherName ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Gender', _profileData?.gender ?? user?.gender ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Mobile Number', _profileData?.mobileNumber ?? user?.mobileNumber ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('CNIC', _profileData?.cnic ?? user?.cnic ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Domicile', _profileData?.domicile ?? user?.domicile ?? 'N/A'),
                      const Divider(),
                      _buildInfoRow('Designation', _profileData?.designationName ?? user?.designationName ?? 'N/A'),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

