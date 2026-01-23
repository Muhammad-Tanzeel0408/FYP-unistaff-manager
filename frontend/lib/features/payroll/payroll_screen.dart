import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PayrollScreen extends StatelessWidget {
  const PayrollScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final payrollModules = [
      _PayrollModule(
        title: 'Manage Allowances',
        icon: Icons.card_giftcard,
        route: '/payroll/manage-allowances',
      ),
      _PayrollModule(
        title: 'Basic Salaries',
        icon: Icons.account_balance_wallet,
        route: '/payroll/basic-salaries',
      ),
      _PayrollModule(
        title: 'Employee Allowances',
        icon: Icons.person_add_alt,
        route: '/payroll/employee-allowances',
      ),
      _PayrollModule(
        title: 'Manage Deductions',
        icon: Icons.remove_circle_outline,
        route: '/payroll/manage-deductions',
      ),
      _PayrollModule(
        title: 'Employee Deductions',
        icon: Icons.person_remove_alt_1,
        route: '/payroll/employee-deductions',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payroll'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: payrollModules.length,
          itemBuilder: (context, index) {
            final module = payrollModules[index];
            return _PayrollCard(
              title: module.title,
              icon: module.icon,
              onTap: () => context.push(module.route),
            );
          },
        ),
      ),
    );
  }
}

class _PayrollModule {
  final String title;
  final IconData icon;
  final String route;

  _PayrollModule({
    required this.title,
    required this.icon,
    required this.route,
  });
}

class _PayrollCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _PayrollCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(height: 12),
              Text(
                title,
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
