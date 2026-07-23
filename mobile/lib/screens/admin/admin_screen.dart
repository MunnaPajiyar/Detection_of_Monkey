import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/admin_provider.dart';
import '../../themes/app_colors.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/status_badge.dart';

/// Admin / Super Admin panel: farmer approval queue + registered device
/// overview (RBAC-gated — only reachable from the Dashboard app bar for
/// admin/super_admin roles).
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AdminProvider>().loadAll());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final admin = context.watch<AdminProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        bottom: TabBar(controller: _tabController, tabs: [Tab(text: l10n.pendingFarmers), Tab(text: l10n.registeredDevices)]),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AdminProvider>().loadAll(),
        child: TabBarView(
          controller: _tabController,
          children: [
            admin.pendingFarmers.isEmpty
                ? EmptyState(icon: Icons.how_to_reg_outlined, title: l10n.noPendingFarmers)
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: admin.pendingFarmers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final farmer = admin.pendingFarmers[index];
                      return Card(
                        child: ListTile(
                          title: Text(farmer.fullName ?? farmer.farmName),
                          subtitle: Text('${farmer.farmName}\n${farmer.phoneNumber ?? ''}'),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.check_circle, color: AppColors.safeGreen),
                                tooltip: l10n.approve,
                                onPressed: () => context.read<AdminProvider>().approveFarmer(farmer.id),
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel, color: AppColors.alertRed),
                                tooltip: l10n.reject,
                                onPressed: () => context.read<AdminProvider>().rejectFarmer(farmer.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            admin.devices.isEmpty
                ? const EmptyState(icon: Icons.developer_board_off_outlined, title: 'No devices registered')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: admin.devices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final device = admin.devices[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.developer_board_rounded),
                          title: Text(device.name),
                          subtitle: Text('${device.farmName ?? ''} • ${device.ipAddress ?? 'no IP'}'),
                          trailing: StatusBadge(
                            label: device.isOnline ? l10n.online : l10n.offline,
                            color: device.isOnline ? AppColors.safeGreen : AppColors.alertRed,
                          ),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
