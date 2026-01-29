import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../core/permissions.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final notificationsState = ref.watch(notificationsProvider);
    final user = authState.user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Fetch notifications when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!notificationsState.isLoading && notificationsState.notifications.isEmpty) {
        ref.read(notificationsProvider.notifier).fetchNotifications();
      }
    });

    final availableModules = Permissions.getAvailableModules(user.role);

    return Scaffold(
      appBar: AppBar(
        title: const Text('University Staff Manager'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'change_password') {
                if (context.mounted) {
                  context.go('/change-password');
                }
              } else if (value == 'logout') {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  context.go('/login');
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'change_password',
                child: Text('Change Password'),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Text('Logout'),
              ),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: availableModules.length,
          itemBuilder: (context, index) {
            final module = availableModules[index];
            return _ModuleCard(
              module: module,
              notificationsState: module == 'notifications' ? notificationsState : null,
              onTap: () {
                _navigateToModule(context, module);
              },
            );
          },
        ),
      ),
    );
  }

  void _navigateToModule(BuildContext context, String module) {
    switch (module) {
      case 'profile':
        context.push('/profile');
        break;
      case 'attendance':
        context.push('/attendance');
        break;
      case 'apply_leave':
        context.push('/apply-leave');
        break;
      case 'leave_history':
        context.push('/leave-history');
        break;
      case 'leave_requests':
        context.push('/leave-requests');
        break;
      case 'view_salary':
        context.push('/view-salary');
        break;
      case 'notifications':
        context.push('/notifications');
        break;
      case 'manage_employees':
        context.push('/employees');
        break;
      case 'manage_departments':
        context.push('/departments');
        break;
      case 'manage_designations':
        context.push('/designations');
        break;
      case 'current_employees':
        context.push('/current-employees');
        break;
      case 'payroll':
        context.push('/payroll');
        break;
    }
  }
}

class _ModuleCard extends StatelessWidget {
  final String module;
  final VoidCallback onTap;
  final NotificationsState? notificationsState;

  const _ModuleCard({
    required this.module,
    required this.onTap,
    this.notificationsState,
  });

  IconData _getIconForModule(String module) {
    switch (module) {
      case 'profile':
        return Icons.person;
      case 'attendance':
        return Icons.event;
      case 'apply_leave':
        return Icons.event_available;
      case 'leave_history':
        return Icons.history;
      case 'view_salary':
        return Icons.account_balance_wallet;
      case 'notifications':
        return Icons.notifications;
      case 'leave_requests':
        return Icons.assignment;
      case 'manage_employees':
        return Icons.people;
      case 'manage_departments':
        return Icons.business;
      case 'manage_designations':
        return Icons.work;
      case 'current_employees':
        return Icons.people_outline;
      case 'payroll':
        return Icons.payments;
      default:
        return Icons.folder;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNotificationsModule = module == 'notifications';
    final unreadCount = notificationsState != null 
        ? notificationsState!.notifications.where((n) => !n.isRead).length 
        : 0;
    final isLoadingNotifications = notificationsState?.isLoading ?? false;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    _getIconForModule(module),
                    size: 48,
                    color: Theme.of(context).primaryColor,
                  ),
                  if (isNotificationsModule && isLoadingNotifications)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ),
                    )
                  else if (isNotificationsModule && unreadCount > 0)
                    Positioned(
                      right: -6,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 24,
                          minHeight: 24,
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                Permissions.getModuleName(module),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

