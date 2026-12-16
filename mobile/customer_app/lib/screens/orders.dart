import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'account.dart';
import 'shell.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  /// Bump to make the list reload (e.g. after checkout).
  static final refresh = ValueNotifier<int>(0);

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.t('tab.orders')),
          bottom: TabBar(
            indicatorColor: RC.accent,
            labelColor: RC.text1,
            unselectedLabelColor: RC.text3,
            tabs: [Tab(text: context.t('orders.active')), Tab(text: context.t('orders.past'))],
          ),
        ),
        body: ValueListenableBuilder<int>(
          valueListenable: OrdersScreen.refresh,
          builder: (context, v, _) => TabBarView(children: [
            _OrderList(key: ValueKey('active$v'), scope: 'active'),
            _OrderList(key: ValueKey('past$v'), scope: 'past'),
          ]),
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({super.key, required this.scope});
  final String scope;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return AsyncView<List<Order>>(
      live: true,
      loading: const SkeletonList(height: 112),
      load: () async => (await context.api.get('/customer/orders', query: {'scope': scope, 'per_page': 50})).list.map(Order.new).toList(),
      builder: (context, orders, reload) => orders.isEmpty
          ? EmptyState(icon: Icons.receipt_long_outlined, title: context.t('orders.none'), subtitle: context.t('cart.emptySub'), action: OutlinedButton(onPressed: () => CustomerShell.tab.value = 1, child: Text(context.t('home.categories'))))
          : RefreshIndicator(
              onRefresh: reload,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final o = orders[i];
                  return Panel(
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)));
                      unawaited(reload());
                    },
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Mono(o.number), const Spacer(), StatusChip(o.status)]),
                      const SizedBox(height: 10),
                      Text(o.items.map((it) => it.title(lang)).join('، '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.store_outlined, size: 15, color: RC.text3),
                        const SizedBox(width: 4),
                        Expanded(child: Text(o.store.name(lang), style: const TextStyle(color: RC.text3, fontSize: 12.5), overflow: TextOverflow.ellipsis)),
                        Text(Fmt.money(o.total, lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      if (o.delivery != null && const ['picked_up', 'on_the_way'].contains(o.delivery!.status)) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: RC.accentSoft, borderRadius: BorderRadius.circular(8)),
                          child: Row(children: [
                            const Icon(Icons.local_shipping_rounded, color: RC.accentInk, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${o.delivery!.driver?.name ?? ''} — ${context.t('st.on_the_way')}', style: const TextStyle(color: RC.accentInk, fontWeight: FontWeight.w600))),
                            Text(context.t('orders.track'), style: const TextStyle(color: RC.accentInk, decoration: TextDecoration.underline)),
                          ]),
                        ),
                      ],
                    ]),
                  );
                },
              ),
            ),
    );
  }
}

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final int orderId;

  static const _flow = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery', 'delivered'];

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('common.details'))),
      body: AsyncView<ApiResponse>(
        live: true,
        load: () => context.api.get('/customer/orders/$orderId'),
        builder: (context, res, reload) {
          final o = Order(res.map);
          final code = res.meta['delivery_code'] as String?;
          final canCancel = res.meta['can_cancel'] == true;
          final d = o.delivery;
          final reached = {for (final h in o.history) h.to: h.at};
          final terminal = const ['cancelled', 'rejected', 'returned'].contains(o.status);
          final steps = terminal
              ? [for (final h in o.history) (context.t('st.${h.to}'), Fmt.dateTime(h.at, lang), true)]
              : [for (final s in _flow) (context.t('st.$s'), reached[s] == null ? '' : Fmt.time(reached[s]!, lang), reached.containsKey(s))];

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 32), children: [
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Mono(o.number, size: 15), const Spacer(), StatusChip(o.status)]),
                  const SizedBox(height: 6),
                  Text('${o.store.name(lang)} · ${Fmt.dateTime(o.placedAt, lang)}', style: const TextStyle(color: RC.text3)),
                  if (o.reason != null) ...[const SizedBox(height: 10), Text(o.reason!, style: const TextStyle(color: RC.bad))],
                ]),
              ),
              if (code != null) ...[
                const SizedBox(height: 12),
                Panel(
                  color: RC.ink800,
                  child: Column(children: [
                    Text(context.t('orders.code'), style: const TextStyle(color: RC.ink300)),
                    const SizedBox(height: 6),
                    Directionality(textDirection: TextDirection.ltr, child: Text(code.split('').join(' '), style: monoStyle(30).copyWith(color: Colors.white, letterSpacing: 4))),
                    const SizedBox(height: 4),
                    Text(context.t('orders.codeHint'), textAlign: TextAlign.center, style: const TextStyle(color: RC.ink300, fontSize: 12.5)),
                  ]),
                ),
              ],
              if (d != null && const ['picked_up', 'on_the_way'].contains(d.status)) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: RC.accent),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TrackingScreen(orderId: o.id))),
                  icon: const Icon(Icons.map_rounded),
                  label: Text(context.t('orders.track')),
                ),
              ],
              SectionTitle.flush(context.t('orders.timeline')),
              Panel(child: Timeline(steps: steps)),
              if (d != null) ...[
                SectionTitle.flush(context.t('orders.driver')),
                Panel(
                  child: Row(children: [
                    Avatar(name: d.driver?.name ?? ''),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.driver?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      if (d.vehicle != null) Row(children: [Text('${d.vehicle!.make} ${d.vehicle!.model} ', style: const TextStyle(color: RC.text3, fontSize: 12.5)), PlateBadge(d.vehicle!.plate)]),
                    ])),
                    if (d.isOpen && d.driver != null) IconButton.filledTonal(tooltip: context.t('common.call'), onPressed: () => callPhone(d.driver!.phone), icon: const Icon(Icons.call_rounded)),
                  ]),
                ),
              ],
              SectionTitle.flush(context.t('orders.items')),
              Panel(
                child: Column(children: [
                  for (final it in o.items)
                    Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [Expanded(child: Text('${it.title(lang)} × ${it.quantity}')), Text(Fmt.money(it.lineTotal, lang))])),
                  const Divider(height: 20),
                  Row(children: [Text(context.t('checkout.delivery'), style: const TextStyle(color: RC.text3)), const Spacer(), Text(Fmt.money(o.deliveryFee, lang), style: const TextStyle(color: RC.text3))]),
                  const SizedBox(height: 6),
                  Row(children: [Text(context.t('common.total'), style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Text(Fmt.money(o.total, lang), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
                  const SizedBox(height: 6),
                  Row(children: [const Icon(Icons.payments_outlined, size: 16, color: RC.text3), const SizedBox(width: 6), Text(context.t('checkout.cod'), style: const TextStyle(color: RC.text3))]),
                ]),
              ),
              SectionTitle.flush(context.t('checkout.address')),
              Panel(child: Row(children: [const Icon(Icons.location_on_outlined, color: RC.text3), const SizedBox(width: 8), Expanded(child: Text(o.addressLine))])),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NewTicketScreen(kind: o.isActive ? 'general' : 'order_problem', orderId: o.id, subject: o.number))),
                icon: const Icon(Icons.support_agent_rounded),
                label: Text(o.isActive ? context.t('orders.contact') : context.t('orders.report')),
              ),
              if (canCancel) ...[
                const SizedBox(height: 10),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: RC.bad),
                  onPressed: () async {
                    final reason = await _askReason(context);
                    if (reason == null || !context.mounted) return;
                    final ok = await guarded(context, () => context.api.post('/customer/orders/${o.id}/cancel', {'reason': reason}));
                    if (ok != null) unawaited(reload());
                  },
                  child: Text(context.t('orders.cancel')),
                ),
              ],
            ]),
          );
        },
      ),
    );
  }

  Future<String?> _askReason(BuildContext context) {
    final reasons = context.lang == 'ar'
        ? ['وجدت القطعة في مكان أقرب', 'طلبت القطعة بالخطأ', 'تأخر المحل في الرد', 'سبب آخر']
        : ['Found it closer', 'Ordered by mistake', 'Store too slow to respond', 'Other'];
    return showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(ctx.t('orders.cancelReason'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          for (final r in reasons) ListTile(title: Text(r), onTap: () => Navigator.pop(ctx, r)),
        ]),
      ),
    );
  }
}

/// Live position of the driver on the road to the customer. Polls every 8 s while open.
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.orderId});
  final int orderId;
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final _map = MapController();
  Map<String, dynamic>? _data;
  RoadRoute? _route;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final r = await context.api.get('/customer/orders/${widget.orderId}/tracking');
      if (!mounted) return;
      setState(() => _data = r.map);
      if (r.map['available'] != true) _timer?.cancel();
    } on ApiException catch (_) {} // keep the last known position; the next poll may succeed
  }

  static LatLng? _point(dynamic m) => m is Map && m['lat'] != null ? LatLng(double.parse('${m['lat']}'), double.parse('${m['lng']}')) : null;

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent, leading: Padding(padding: const EdgeInsets.all(6), child: Material(color: Colors.white, shape: const CircleBorder(), elevation: 2, child: BackButton(onPressed: () => Navigator.pop(context))))),
      body: switch (d) {
        null => const Center(child: CircularProgressIndicator()),
        _ when d['available'] == true => _live(d),
        _ when d['status'] == 'delivered' => EmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: context.t('track.done'),
            subtitle: context.t('track.doneSub'),
            action: FilledButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.done'))),
          ),
        _ => EmptyState(icon: Icons.schedule_rounded, title: context.t('track.notStarted')),
      },
    );
  }

  Widget _live(Map<String, dynamic> d) {
    final pos = _point(d['position']), dest = _point(d['destination']), origin = _point(d['origin']);
    final driver = d['driver'] as Map<String, dynamic>?;
    final vehicle = d['vehicle'] as Map<String, dynamic>?;
    final minutes = _route?.minutes ?? (d['eta_minutes'] as num?)?.round();
    final at = DateTime.tryParse('${(d['position'] as Map?)?['at']}');
    final shown = [if (pos != null) pos, if (dest != null) dest, if (pos == null && origin != null) origin];
    return Stack(children: [
      RabbishMap(
        controller: _map,
        fitPadding: const EdgeInsets.fromLTRB(50, 120, 50, 260),
        pins: [
          if (origin != null) MapPin(point: origin, kind: 'store'),
          if (dest != null) MapPin(point: dest, kind: 'destination'),
          if (pos != null) MapPin(point: pos, kind: 'driver', label: '${driver?['name'] ?? ''}'),
        ],
        road: pos != null && dest != null ? (pos, dest) : null,
        onRoute: (r) => setState(() => _route = r),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (shown.length > 1)
            Padding(
              padding: const EdgeInsets.all(16),
              child: FloatingActionButton.small(
                backgroundColor: Colors.white,
                foregroundColor: RC.ink800,
                tooltip: context.t('orders.track'),
                onPressed: () => _map.fitCamera(CameraFit.coordinates(coordinates: shown, padding: const EdgeInsets.fromLTRB(50, 120, 50, 260), maxZoom: 16)),
                child: const Icon(Icons.center_focus_strong_rounded),
              ),
            ),
          Container(
            decoration: const BoxDecoration(color: RC.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Color(0x2215171A), blurRadius: 24, offset: Offset(0, -6))]),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (pos == null)
                    Text(context.t('track.waiting'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))
                  else
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(context.t('track.arriving'), style: const TextStyle(color: RC.text2, fontSize: 13)),
                          Text('${minutes ?? '…'} ${context.t('common.min')}', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w700, height: 1.2)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        if (_route != null) Text('${_route!.km.toStringAsFixed(1)} ${context.t('common.km')}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (at != null) Text('${context.t('track.updated')} ${Fmt.ago(at, context.lang)}', style: const TextStyle(color: RC.text3, fontSize: 12)),
                      ]),
                    ]),
                  const Divider(height: 28),
                  Row(children: [
                    Avatar(name: '${driver?['name'] ?? ''}', size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${driver?['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                        const SizedBox(height: 4),
                        Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          Text('${vehicle?['make'] ?? ''} ${vehicle?['model'] ?? ''}', style: const TextStyle(color: RC.text2, fontSize: 13)),
                          if (vehicle?['plate_no'] != null) PlateBadge('${vehicle!['plate_no']}'),
                        ]),
                      ]),
                    ),
                    IconButton.filled(
                      tooltip: context.t('common.call'),
                      style: IconButton.styleFrom(backgroundColor: RC.good, minimumSize: const Size(50, 50)),
                      onPressed: () => callPhone(driver?['phone'] as String?),
                      icon: const Icon(Icons.call_rounded),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}
