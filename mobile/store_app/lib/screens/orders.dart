import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'shell.dart';

const _filters = {
  'new': 'pending',
  'work': 'accepted,preparing,ready_for_delivery',
  'road': 'out_for_delivery',
  'done': 'delivered,completed',
  'closed': 'cancelled,rejected,returned',
};

class StoreOrdersScreen extends StatefulWidget {
  const StoreOrdersScreen({super.key});
  @override
  State<StoreOrdersScreen> createState() => _StoreOrdersScreenState();
}

class _StoreOrdersScreenState extends State<StoreOrdersScreen> {
  String _f = 'new';

  String _label(BuildContext c, String k) => switch (k) {
        'new' => c.t('st.pending'),
        'work' => c.t('store.inProgress'),
        'road' => c.t('st.out_for_delivery'),
        'done' => c.t('store.completed'),
        _ => c.t('st.cancelled'),
      };

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: StoreHeader(title: context.t('store.orders')),
      body: Column(children: [
        SizedBox(
          height: 48,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), children: [
            for (final k in _filters.keys)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(label: Text(_label(context, k)), selected: _f == k, labelStyle: TextStyle(color: _f == k ? Colors.white : RC.text2), onSelected: (_) => setState(() => _f = k)),
              ),
          ]),
        ),
        Expanded(
          child: AsyncView<List<Order>>(
            key: ValueKey(_f),
            live: true,
            loading: const SkeletonList(height: 120),
            load: () async => (await context.api.get('/store/orders', query: {'status': _filters[_f], 'per_page': 50})).list.map(Order.new).toList(),
            builder: (context, list, reload) => list.isEmpty
                ? EmptyState(icon: Icons.inbox_outlined, title: context.t('orders.none'))
                : RefreshIndicator(
                    onRefresh: reload,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final o = list[i];
                        return Panel(
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => StoreOrderDetail(orderId: o.id)));
                            await reload();
                          },
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [Mono(o.number), const SizedBox(width: 8), Text(Fmt.ago(o.placedAt, lang), style: const TextStyle(color: RC.text3, fontSize: 12)), const Spacer(), StatusChip(o.status)]),
                            const SizedBox(height: 8),
                            Text(o.items.map((it) => '${it.title(lang)} × ${it.quantity}').join('، '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Row(children: [
                              const Icon(Icons.person_outline_rounded, size: 15, color: RC.text3),
                              const SizedBox(width: 4),
                              Expanded(child: Text('${o.customer?['name'] ?? ''} · ${o.address['district'] ?? ''}', style: const TextStyle(color: RC.text3, fontSize: 12.5), overflow: TextOverflow.ellipsis)),
                              Text(Fmt.money(o.total, lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                            ]),
                            if (o.delivery != null) ...[
                              const SizedBox(height: 8),
                              Row(children: [
                                const Icon(Icons.local_shipping_outlined, size: 15, color: RC.text3),
                                const SizedBox(width: 4),
                                Text(o.delivery!.driver?.name ?? '', style: const TextStyle(fontSize: 12.5)),
                                const SizedBox(width: 6),
                                StatusChip(o.delivery!.status),
                              ]),
                            ],
                          ]),
                        );
                      },
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

/// Order detail with the actions allowed for its current status and the user's role.
class StoreOrderDetail extends StatefulWidget {
  const StoreOrderDetail({super.key, required this.orderId});
  final int orderId;
  @override
  State<StoreOrderDetail> createState() => _StoreOrderDetailState();
}

class _StoreOrderDetailState extends State<StoreOrderDetail> {
  int _v = 0;
  bool _busy = false;

  Future<void> _act(String action, [Map<String, dynamic>? body]) async {
    setState(() => _busy = true);
    final ok = await guarded(context, () => context.api.post('/store/orders/${widget.orderId}/$action', body));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok != null) _v++;
    });
  }

  Future<void> _reject() async {
    final r = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.t('store.rejectReason'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final k in const ['reserved', 'defect', 'mismatch', 'range']) ListTile(title: Text(ctx.t('store.rej.$k')), onTap: () => Navigator.pop(ctx, ctx.t('store.rej.$k'))),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (r != null) await _act('reject', {'reason': r});
  }

  Future<void> _assign(Order o) async {
    final drivers = (await guarded(context, () => context.api.get('/store/fleet/drivers')))?.list.map(Driver.new).toList();
    if (drivers == null || !mounted) return;
    final picked = await showModalBottomSheet<Driver>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.t('store.assign'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Text(ctx.t('store.chooseDriver'), style: const TextStyle(color: RC.text3))),
          for (final d in drivers)
            ListTile(
              enabled: d.vehicle != null && const ['available', 'on_delivery'].contains(d.status),
              leading: Avatar(name: d.name),
              title: Text(d.name),
              subtitle: Row(children: [
                if (d.vehicle != null) PlateBadge(d.vehicle!.plate),
                const SizedBox(width: 6),
                Text('${d.activeDeliveries.length} ${ctx.t('store.tasksUnit')}', style: const TextStyle(fontSize: 12)),
              ]),
              trailing: StatusChip(d.status),
              onTap: () => Navigator.pop(ctx, d),
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _busy = true);
      final ok = await guarded(context, () => context.api.post('/store/orders/${o.id}/delivery', {'driver_id': picked.id, 'fleet_vehicle_id': picked.vehicle?.id}));
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (ok != null) _v++;
      });
      if (ok != null) toast(context, '${context.t('store.assigned')} ${picked.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final s = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: Text(context.t('common.details'))),
      body: AsyncView<Order>(
        key: ValueKey(_v),
        live: true,
        loading: const SkeletonList(height: 130),
        load: () async => Order((await context.api.get('/store/orders/${widget.orderId}')).map),
        builder: (context, o, reload) {
          final d = o.delivery;
          final canManage = s.can('orders.manage');
          final canAssign = s.can('deliveries.assign');
          final actions = <Widget>[
            if (canManage && o.status == 'pending') ...[
              Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: RC.bad), onPressed: _busy ? null : _reject, child: Text(context.t('store.reject')))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: RC.good), onPressed: _busy ? null : () => _act('accept'), child: Text(context.t('store.accept')))),
            ],
            if (canManage && o.status == 'accepted') Expanded(child: FilledButton(onPressed: _busy ? null : () => _act('prepare'), child: Text(context.t('store.startPreparing')))),
            if (canManage && o.status == 'preparing') Expanded(child: FilledButton(onPressed: _busy ? null : () => _act('ready'), child: Text(context.t('store.markReady')))),
            if (canAssign && const ['accepted', 'preparing', 'ready_for_delivery'].contains(o.status) && (d == null || const ['assigned', 'acknowledged', 'failed'].contains(d.status))) ...[
              if (o.status != 'ready_for_delivery' && canManage) const SizedBox(width: 10),
              Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: RC.accent), onPressed: _busy ? null : () => _assign(o), icon: const Icon(Icons.local_shipping_rounded), label: Text(d == null ? context.t('store.assign') : context.t('store.reassign')))),
            ],
            if (canManage && o.status == 'delivered') Expanded(child: FilledButton(onPressed: _busy ? null : () => _act('complete'), child: Text(context.t('store.complete')))),
          ];

          return Column(children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: reload,
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                  Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Mono(o.number, size: 15), const Spacer(), StatusChip(o.status)]),
                      const SizedBox(height: 6),
                      Text(Fmt.dateTime(o.placedAt, lang), style: const TextStyle(color: RC.text3)),
                      if (o.reason != null) ...[const SizedBox(height: 8), Text(o.reason!, style: const TextStyle(color: RC.bad))],
                      if (o.customerNote != null) ...[
                        const SizedBox(height: 10),
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: RC.warnSoft, borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.sticky_note_2_outlined, size: 18, color: RC.warn), const SizedBox(width: 8), Expanded(child: Text(o.customerNote!, style: const TextStyle(color: RC.warn)))])),
                      ],
                    ]),
                  ),
                  SectionTitle.flush(context.t('orders.items')),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (final it in o.items)
                        Builder(builder: (context) {
                          final part = (it.json['part'] as Map<String, dynamic>?) == null ? null : Part(it.json['part'] as Map<String, dynamic>);
                          return ListTile(
                            leading: PartImage.of(part, size: 48, radius: 8),
                            title: Text('${it.title(lang)} × ${it.quantity}'),
                            subtitle: part == null ? null : Text('${part.sku} · ${context.t('store.onHand')} ${part.onHand} · ${context.t('store.reserved')} ${part.reserved}', style: const TextStyle(fontSize: 12)),
                            trailing: Text(Fmt.money(it.lineTotal, lang), style: const TextStyle(fontWeight: FontWeight.w600)),
                          );
                        }),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Column(children: [
                          Row(children: [Text(context.t('checkout.delivery'), style: const TextStyle(color: RC.text3)), const Spacer(), Text('${o.distanceKm} ${context.t('common.km')} · ${Fmt.money(o.deliveryFee, lang)}', style: const TextStyle(color: RC.text3))]),
                          const SizedBox(height: 6),
                          Row(children: [Text(context.t('common.total'), style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Text(Fmt.money(o.total, lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))]),
                          const SizedBox(height: 4),
                          Row(children: [Text(context.t('checkout.cod'), style: const TextStyle(color: RC.text3, fontSize: 12.5)), const Spacer(), StatusChip(o.paymentStatus == 'paid' ? 'completed' : 'pending', label: context.t(o.paymentStatus == 'paid' ? 'store.collected' : 'store.unpaid'))]),
                        ]),
                      ),
                    ]),
                  ),
                  SectionTitle.flush(context.t('drv.customer')),
                  Panel(
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${o.customer?['name'] ?? o.address['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Mono('${o.customer?['phone'] ?? o.address['phone'] ?? ''}', color: RC.text3),
                        const SizedBox(height: 4),
                        Text(o.addressLine, style: const TextStyle(color: RC.text2)),
                      ])),
                      IconButton.filledTonal(tooltip: context.t('store.call'), onPressed: () => callPhone('${o.customer?['phone'] ?? o.address['phone']}'), icon: const Icon(Icons.call_rounded)),
                    ]),
                  ),
                  if (o.address['lat'] != null) ...[const SizedBox(height: 10), _OrderMap(order: o)],
                  if (d != null) ...[
                    SectionTitle.flush(context.t('checkout.delivery')),
                    Panel(
                      child: Row(children: [
                        Avatar(name: d.driver?.name ?? ''),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.driver?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          if (d.vehicle != null) PlateBadge(d.vehicle!.plate),
                        ])),
                        StatusChip(d.status),
                        if ((d.driver?.phone ?? '').isNotEmpty) IconButton(tooltip: context.t('common.call'), onPressed: () => callPhone(d.driver!.phone), icon: const Icon(Icons.call_outlined, size: 21)),
                      ]),
                    ),
                  ],
                  SectionTitle.flush(context.t('orders.timeline')),
                  Panel(child: Timeline(steps: [for (final h in o.history) (context.t('st.${h.to}'), Fmt.time(h.at, lang), true)])),
                ]),
              ),
            ),
            if (actions.isNotEmpty)
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  decoration: const BoxDecoration(color: RC.surface, border: Border(top: BorderSide(color: RC.line))),
                  child: Row(children: actions),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

/// Where the order goes, with the road from the store and its length.
class _OrderMap extends StatefulWidget {
  const _OrderMap({required this.order});
  final Order order;
  @override
  State<_OrderMap> createState() => _OrderMapState();
}

class _OrderMapState extends State<_OrderMap> {
  RoadRoute? _route;

  @override
  Widget build(BuildContext context) {
    final store = StoreRef(context.session.user?['store'] as Map<String, dynamic>? ?? const {});
    final from = store.lat == null ? null : LatLng(store.lat!, store.lng!);
    final to = LatLng(widget.order.lat, widget.order.lng);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      RabbishMap(
        height: 190,
        pins: [if (from != null) MapPin(point: from, kind: 'store'), MapPin(point: to, kind: 'destination')],
        road: from == null ? null : (from, to),
        onRoute: (r) => setState(() => _route = r),
      ),
      if (_route != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('${_route!.km.toStringAsFixed(1)} ${context.t('common.km')} · ${_route!.minutes} ${context.t('common.min')}', style: const TextStyle(color: RC.text2, fontSize: 13)),
        ),
    ]);
  }
}
