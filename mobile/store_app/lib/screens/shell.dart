import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'dashboard.dart';
import 'fleet.dart';
import 'inventory.dart';
import 'more.dart';
import 'orders.dart';

/// Opens what a notification is about, when this staff member may see it.
void openNotification(BuildContext context, Map<String, dynamic> data) {
  final s = context.session;
  final order = int.tryParse('${data['order_id']}');
  final ticket = int.tryParse('${data['ticket_id']}');
  final screen = ticket != null && s.can('support.reply')
      ? TicketThreadScreen(id: ticket)
      : (order != null && s.can('orders.view') ? StoreOrderDetail(orderId: order) : null);
  if (screen != null) Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}

/// Tabs are built from the signed-in staff member's permissions (owner/manager/inventory/sales).
class StoreShell extends StatefulWidget {
  const StoreShell({super.key});
  @override
  State<StoreShell> createState() => _StoreShellState();
}

class _StoreShellState extends State<StoreShell> {
  int _tab = 0;
  late final PushService _push = context.push;

  @override
  void initState() {
    super.initState();
    _push.onOpen = (data) {
      if (mounted) openNotification(context, data);
    };
  }

  @override
  void dispose() {
    _push.onOpen = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final tabs = <(String, IconData, IconData, Widget)>[
      if (s.can('dashboard.view')) ('store.dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, const DashboardScreen()),
      if (s.can('orders.view')) ('store.orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded, const StoreOrdersScreen()),
      if (s.can('inventory.view')) ('store.inventory', Icons.inventory_2_outlined, Icons.inventory_2_rounded, const InventoryScreen()),
      if (s.can('fleet.view')) ('store.fleet', Icons.local_shipping_outlined, Icons.local_shipping_rounded, const FleetScreen()),
      ('store.more', Icons.menu_rounded, Icons.menu_rounded, const MoreScreen()),
    ];
    final i = _tab.clamp(0, tabs.length - 1);
    return PopScope(
      canPop: i == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _tab = 0);
      },
      child: Scaffold(
      body: IndexedStack(index: i, children: [for (final t in tabs) t.$4]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => _tab = v),
        destinations: [for (final t in tabs) NavigationDestination(icon: Icon(t.$2), selectedIcon: Icon(t.$3), label: context.t(t.$1))],
      ),
      ),
    );
  }
}

/// Header with store name and the staff member's role.
class StoreHeader extends StatelessWidget implements PreferredSizeWidget {
  const StoreHeader({super.key, required this.title, this.actions, this.bottom});
  final String title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final user = context.watch<Session>().user ?? const {};
    final store = user['store'] as Map<String, dynamic>?;
    return AppBar(
      toolbarHeight: 64,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(height: 1.25)),
        Text('${context.i18n.pick(store, 'name')} · ${context.t('role.${user['role'] ?? 'owner'}')}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: RC.text3, fontWeight: FontWeight.w400)),
      ]),
      actions: [...?actions, NotificationBell(onOpen: (d) => openNotification(context, d)), const SizedBox(width: 4)],
      bottom: bottom,
    );
  }
}
