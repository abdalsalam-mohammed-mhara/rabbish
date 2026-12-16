import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../cart.dart';
import 'account.dart';
import 'cart_checkout.dart';
import 'home.dart';
import 'orders.dart';
import 'search.dart';

/// Opens what a notification is about; used by the bell, the inbox and tapped system notifications.
void openNotification(BuildContext context, Map<String, dynamic> data) {
  final order = int.tryParse('${data['order_id']}');
  final ticket = int.tryParse('${data['ticket_id']}');
  final screen = order != null ? OrderDetailScreen(orderId: order) : (ticket != null ? TicketThreadScreen(id: ticket) : null);
  if (screen != null) Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}

/// Bottom-tab shell. Tabs keep their state (IndexedStack).
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  /// Selected tab; any screen (including pushed routes) can switch tabs: CustomerShell.tab.value = 2.
  static final tab = ValueNotifier<int>(0);

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  final _searchKey = GlobalKey<SearchScreenState>();
  late final PushService _push = context.push;

  int get _tab => CustomerShell.tab.value;
  void _go(int t) => CustomerShell.tab.value = t;

  @override
  void initState() {
    super.initState();
    CustomerShell.tab.value = 0;
    CustomerShell.tab.addListener(_onTab);
    _push.onOpen = (data) {
      if (mounted) openNotification(context, data);
    };
  }

  void _onTab() => setState(() {});

  @override
  void dispose() {
    _push.onOpen = null;
    CustomerShell.tab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.select<CartController, int>((c) => c.count);
    NavigationDestination tab(String key, IconData icon, IconData selected, {int badge = 0}) {
      Widget wrap(IconData i) => Badge(isLabelVisible: badge > 0, label: Text('$badge'), backgroundColor: RC.accent, child: Icon(i));
      return NavigationDestination(icon: wrap(icon), selectedIcon: wrap(selected), label: context.t(key));
    }

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(0);
      },
      child: Scaffold(
        body: IndexedStack(index: _tab, children: [
          HomeScreen(onSearch: ({categoryId, modelId, year}) {
            _searchKey.currentState?.apply(categoryId: categoryId, modelId: modelId, year: year);
            _go(1);
          }),
          SearchScreen(key: _searchKey),
          const CartScreen(),
          const OrdersScreen(),
          const AccountScreen(),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _go,
          destinations: [
            tab('tab.home', Icons.home_outlined, Icons.home_rounded),
            tab('tab.search', Icons.search_rounded, Icons.manage_search_rounded),
            tab('tab.cart', Icons.shopping_bag_outlined, Icons.shopping_bag_rounded, badge: cartCount),
            tab('tab.orders', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
            tab('tab.account', Icons.person_outline_rounded, Icons.person_rounded),
          ],
        ),
      ),
    );
  }
}
