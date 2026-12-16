import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../location_tracker.dart';
import 'delivery.dart';
import 'vehicle.dart';

/// Opens what a notification is about.
void openNotification(BuildContext context, Map<String, dynamic> data) {
  final delivery = int.tryParse('${data['delivery_id']}');
  final screen = delivery != null ? DeliveryScreen(deliveryId: delivery) : (data['type'] == 'announcement' ? const AnnouncementsScreen() : null);
  if (screen != null) Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}

class DriverShell extends StatefulWidget {
  const DriverShell({super.key});
  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  int _tab = 0;
  late final PushService _push = context.push;
  late final LocationTracker _tracker;

  @override
  void initState() {
    super.initState();
    _tracker = context.read<LocationTracker>();
    _push.onOpen = (data) {
      if (mounted) openNotification(context, data);
    };
  }

  @override
  void dispose() {
    _push.onOpen = null;
    // Signed out: never keep sharing the position of someone who left the app.
    scheduleMicrotask(_tracker.stop);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: IndexedStack(index: _tab, children: const [TasksScreen(), HistoryScreen(), VehicleScreen(), ProfileScreen()]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (v) => setState(() => _tab = v),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.assignment_outlined), selectedIcon: const Icon(Icons.assignment_rounded), label: context.t('drv.tasks')),
              NavigationDestination(icon: const Icon(Icons.history_rounded), label: context.t('drv.history')),
              NavigationDestination(icon: const Icon(Icons.local_shipping_outlined), selectedIcon: const Icon(Icons.local_shipping_rounded), label: context.t('drv.vehicle')),
              NavigationDestination(icon: const Icon(Icons.person_outline_rounded), selectedIcon: const Icon(Icons.person_rounded), label: context.t('drv.profile')),
            ],
          ),
        ),
      );
}

/// Home: shift, today's numbers and the tasks the store assigned. There is no open pool of orders.
class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  Future<Map<String, dynamic>> _load(BuildContext context) async {
    final tracker = context.read<LocationTracker>();
    final d = (await context.api.get('/driver/dashboard')).map;
    // Resume sharing after the app was closed in the middle of a delivery.
    final moving = ((d['active'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Delivery.new).where((t) => t.status == 'picked_up' || t.status == 'on_the_way').firstOrNull;
    if (context.mounted && moving != null && !tracker.active) shareLocation(context, moving);
    return d;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AsyncView<Map<String, dynamic>>(
          live: true,
          load: () => _load(context),
          builder: (context, d, reload) {
            final tracker = context.watch<LocationTracker>();
            final stats = d['stats'] as Map<String, dynamic>;
            final tasks = ((d['active'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Delivery.new).toList();
            final current = tasks.where((t) => t.id == tracker.deliveryId).firstOrNull;
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                _ShiftHeader(data: d, reload: reload),
                const SubscriptionAlert(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(children: [
                    Expanded(child: KpiTile(label: context.t('drv.delivered'), value: '${stats['delivered_today']}')),
                    const SizedBox(width: 10),
                    Expanded(child: KpiTile(label: context.t('drv.failed'), value: '${stats['failed_today']}')),
                    const SizedBox(width: 10),
                    Expanded(child: KpiTile(label: context.t('drv.cash'), value: money(context, stats['cash_on_hand'] as int))),
                  ]),
                ),
                if (current != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: tracker.blocked
                        ? LocationBlockedBanner(delivery: current)
                        : Panel(
                            color: RC.accentSoft,
                            padding: const EdgeInsets.all(12),
                            child: Row(children: [
                              const Icon(Icons.my_location_rounded, color: RC.accentInk, size: 20),
                              const SizedBox(width: 10),
                              Expanded(child: Text(context.t('drv.sharing'), style: const TextStyle(color: RC.accentInk, height: 1.5))),
                            ]),
                          ),
                  ),
                SectionTitle('${context.t('drv.tasks')} (${tasks.length})'),
                if (tasks.isEmpty)
                  EmptyState(icon: Icons.inbox_outlined, title: context.t('drv.noTasks'), subtitle: context.t('drv.noTasksSub'))
                else
                  for (final t in tasks) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: _TaskCard(task: t, reload: reload)),
              ]),
            );
          },
        ),
      );
}

class _ShiftHeader extends StatefulWidget {
  const _ShiftHeader({required this.data, required this.reload});
  final Map<String, dynamic> data;
  final Future<void> Function() reload;
  @override
  State<_ShiftHeader> createState() => _ShiftHeaderState();
}

class _ShiftHeaderState extends State<_ShiftHeader> {
  bool _busy = false;

  Future<void> _toggle(bool working) async {
    if (!working) {
      final checked = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const InspectionScreen(phase: 'pre_shift')));
      if (checked != true || !mounted) return;
    }
    setState(() => _busy = true);
    final r = await guarded(context, () => context.api.post(working ? '/driver/shift/end' : '/driver/shift/start'));
    if (r != null) await widget.reload();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.data['driver'] as Map<String, dynamic>;
    final driver = Driver(j);
    final store = StoreRef(j['store'] as Map<String, dynamic>? ?? const {});
    final working = widget.data['shift'] != null;
    final worked = widget.data['worked_minutes_today'] as int? ?? 0;
    final user = context.watch<Session>().user;
    return Container(
      decoration: const BoxDecoration(color: RC.ink800, borderRadius: BorderRadius.vertical(bottom: Radius.circular(26))),
      clipBehavior: Clip.antiAlias,
      child: GearBackdrop(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(children: [
              Row(children: [
                Avatar(name: driver.name, url: user?['avatar'] as String?, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(driver.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                    Text(store.name(context.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RC.ink300, fontSize: 13)),
                  ]),
                ),
                NotificationBell(color: Colors.white, onOpen: (d) => openNotification(context, d)),
              ]),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: RC.ink700, borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: working ? const Color(0xFF4CC38A) : RC.ink300, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(context.t(working ? 'drv.onShift' : 'drv.offShift'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    if (driver.vehicle != null) PlateBadge(driver.vehicle!.plate),
                  ]),
                  if (worked > 0 || working)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        Text(context.t('drv.worked'), style: const TextStyle(color: RC.ink200, fontSize: 13)),
                        const Spacer(),
                        Text('${worked ~/ 60}:${(worked % 60).toString().padLeft(2, '0')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: working ? RC.ink600 : RC.accent),
                      onPressed: _busy ? null : () => _toggle(working),
                      child: _busy ? const ButtonSpinner() : Text(context.t(working ? 'drv.endShift' : 'drv.startShift')),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.reload});
  final Delivery task;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    final o = task.order;
    return Panel(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => DeliveryScreen(deliveryId: task.id)));
        await reload();
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Mono(o?.number ?? '', color: RC.text2),
          const SizedBox(width: 8),
          if (task.assignedAt != null) Text(Fmt.ago(task.assignedAt!, context.lang), style: const TextStyle(color: RC.text3, fontSize: 12)),
          const Spacer(),
          StatusChip(task.status),
        ]),
        const SizedBox(height: 10),
        Text(o?.addressLine ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, height: 1.45)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text('${context.t('drv.collect')}: ${money(context, o?.total ?? 0)}', style: const TextStyle(color: RC.text2))),
          const Icon(Icons.chevron_right_rounded, color: RC.ink200),
        ]),
      ]),
    );
  }
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('drv.history'))),
      body: AsyncView<List<Delivery>>(
        live: true,
        loading: const SkeletonList(height: 74),
        load: () async => (await context.api.get('/driver/deliveries', query: {'scope': 'history', 'per_page': 50})).list.map(Delivery.new).toList(),
        builder: (context, list, reload) => list.isEmpty
            ? EmptyState(icon: Icons.history_rounded, title: context.t('drv.noHistory'))
            : RefreshIndicator(
                onRefresh: reload,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final d = list[i];
                    final done = d.status == 'delivered';
                    return Panel(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DeliveryScreen(deliveryId: d.id))),
                      child: Row(children: [
                        Icon(done ? Icons.check_circle_rounded : Icons.cancel_rounded, color: done ? RC.good : RC.bad),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(d.order?.addressLine ?? '', style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Mono(d.order?.number ?? '', size: 12, color: RC.text3),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          if (done) Text(money(context, d.cashCollected ?? d.order?.total ?? 0), style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (d.deliveredAt != null) Text(Fmt.dateTime(d.deliveredAt!, lang), style: const TextStyle(color: RC.text3, fontSize: 12)),
                        ]),
                      ]),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('drv.announcements'))),
        body: AsyncView<List<Map<String, dynamic>>>(
          live: true,
          loading: const SkeletonList(),
          load: () async => (await context.api.get('/driver/announcements')).list,
          builder: (context, list, _) => list.isEmpty
              ? EmptyState(icon: Icons.campaign_outlined, title: context.t('drv.noAnnouncements'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${list[i]['title']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                      const SizedBox(height: 6),
                      Text('${list[i]['body']}', style: const TextStyle(height: 1.6)),
                      const SizedBox(height: 8),
                      Text('${list[i]['author']?['name'] ?? ''} · ${Fmt.ago(DateTime.parse('${list[i]['created_at']}'), context.lang)}', style: const TextStyle(color: RC.text3, fontSize: 12.5)),
                    ]),
                  ),
                ),
        ),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreRef(context.watch<Session>().user?['store'] as Map<String, dynamic>? ?? const {});
    return Scaffold(
      appBar: AppBar(title: Text(context.t('drv.profile'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        ProfileHeader(subtitle: store.name(context.lang)),
        const SizedBox(height: 12),
        const SubscriptionCard(),
        const SizedBox(height: 12),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.campaign_outlined, color: RC.text2, size: 22),
              title: Text(context.t('drv.announcements'), style: const TextStyle(fontWeight: FontWeight.w500)),
              trailing: const Icon(Icons.chevron_right_rounded, color: RC.ink200),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnouncementsScreen())),
            ),
            if (store.phone != null) ...[
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.store_outlined, color: RC.text2, size: 22),
                title: Text(context.t('stores.call'), style: const TextStyle(fontWeight: FontWeight.w500)),
                onTap: () => callPhone(store.phone),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 12),
        const AccountFooter(),
      ]),
    );
  }
}
