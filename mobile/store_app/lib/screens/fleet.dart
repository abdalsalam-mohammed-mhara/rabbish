import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'shell.dart';

/// The store's own fleet: live map, vehicles and drivers.
class FleetScreen extends StatelessWidget {
  const FleetScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: StoreHeader(
            title: context.t('store.fleet'),
            bottom: TabBar(indicatorColor: RC.accent, labelColor: RC.text1, unselectedLabelColor: RC.text3, tabs: [
              Tab(text: context.t('store.liveMap')),
              Tab(text: context.t('store.drivers')),
              Tab(text: context.t('store.vehicles')),
            ]),
          ),
          body: const TabBarView(physics: NeverScrollableScrollPhysics(), children: [_LiveTab(), _DriversTab(), _VehiclesTab()]),
        ),
      );
}

class _LiveTab extends StatefulWidget {
  const _LiveTab();
  @override
  State<_LiveTab> createState() => _LiveTabState();
}

class _LiveTabState extends State<_LiveTab> {
  List<Driver> _drivers = [];
  final _map = MapController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await context.api.get('/store/fleet/live');
      if (mounted) setState(() => _drivers = r.list.map(Driver.new).toList());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreRef(context.watch<Session>().user?['store'] as Map<String, dynamic>? ?? const {});
    final lang = context.lang;
    return Column(children: [
      Expanded(
        child: RabbishMap(
          controller: _map,
          center: store.lat == null ? null : LatLng(store.lat!, store.lng!),
          zoom: 12,
          pins: [
            if (store.lat != null) MapPin(point: LatLng(store.lat!, store.lng!), kind: 'store'),
            for (final d in _drivers)
              if (d.lat != null) MapPin(point: LatLng(d.lat!, d.lng!), kind: d.status == 'on_delivery' ? 'driver' : 'driver_idle', label: d.name),
          ],
        ),
      ),
      SizedBox(
        height: 128,
        child: ListView.separated(
          padding: const EdgeInsets.all(12),
          scrollDirection: Axis.horizontal,
          itemCount: _drivers.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (context, i) {
            final d = _drivers[i];
            final task = d.activeDeliveries.firstOrNull;
            return SizedBox(
              width: 230,
              child: Panel(
                padding: const EdgeInsets.all(12),
                onTap: d.lat == null ? null : () => _map.move(LatLng(d.lat!, d.lng!), 15.5),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)), StatusChip(d.status)]),
                  const SizedBox(height: 6),
                  if (d.vehicle != null) PlateBadge(d.vehicle!.plate),
                  const Spacer(),
                  Text(
                    task == null ? (d.lastSeen == null ? '' : Fmt.ago(d.lastSeen!, lang)) : '${task.order?.number ?? ''} · ${context.t('st.${task.status}')}',
                    style: const TextStyle(fontSize: 12, color: RC.text3),
                    overflow: TextOverflow.ellipsis,
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _DriversTab extends StatefulWidget {
  const _DriversTab();
  @override
  State<_DriversTab> createState() => _DriversTabState();
}

class _DriversTabState extends State<_DriversTab> {
  int _v = 0;

  Future<void> _assignVehicle(Driver d) async {
    final vs = (await guarded(context, () => context.api.get('/store/fleet/vehicles')))?.list.map(FleetVehicle.new).toList();
    if (vs == null || !mounted) return;
    final v = await showModalBottomSheet<FleetVehicle>(
      context: context,
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${ctx.t('store.assignVehicle')} — ${d.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final x in vs)
          ListTile(
            enabled: !const ['maintenance', 'out_of_service'].contains(x.status),
            leading: Icon(_typeIcon(x.type)),
            title: Text('${x.make} ${x.model}'),
            subtitle: Align(alignment: AlignmentDirectional.centerStart, child: PlateBadge(x.plate)),
            trailing: StatusChip(x.status),
            onTap: () => Navigator.pop(ctx, x),
          ),
      ])),
    );
    if (v == null || !mounted) return;
    final ok = await guarded(context, () => context.api.post('/store/fleet/drivers/${d.id}/assign-vehicle', {'fleet_vehicle_id': v.id}));
    if (ok != null) setState(() => _v++);
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<Session>().can('fleet.manage');
    return AsyncView<List<Driver>>(
      key: ValueKey(_v),
      loading: const SkeletonList(height: 120),
      load: () async => (await context.api.get('/store/fleet/drivers')).list.map(Driver.new).toList(),
      builder: (context, list, reload) => ListView(padding: const EdgeInsets.all(16), children: [
        if (canManage) ...[
          Row(children: [
            Expanded(child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: RC.accent),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddDriverScreen()));
                setState(() => _v++);
              },
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(context.t('store.addDriver')),
            )),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: () => _announce(context), icon: const Icon(Icons.campaign_outlined), label: Text(context.t('store.announce')))),
          ]),
          const SizedBox(height: 14),
        ],
        for (final d in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Avatar(name: d.name),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Mono(d.phone, size: 12, color: RC.text3),
                  ])),
                  StatusChip(d.status),
                ]),
                const Divider(height: 22),
                Row(children: [
                  Icon(Icons.local_shipping_outlined, size: 18, color: d.vehicle == null ? RC.bad : RC.text3),
                  const SizedBox(width: 6),
                  d.vehicle == null ? Text(context.t('store.noVehicle'), style: const TextStyle(color: RC.bad)) : PlateBadge(d.vehicle!.plate),
                  const SizedBox(width: 10),
                  Text('${d.deliveredCount} ${context.t('drv.delivered')}', style: const TextStyle(color: RC.text3, fontSize: 12.5)),
                  const Spacer(),
                  IconButton(tooltip: context.t('common.call'), onPressed: () => callPhone(d.phone), icon: const Icon(Icons.call_outlined, size: 20)),
                  if (canManage) TextButton(onPressed: () => _assignVehicle(d), child: Text(context.t('store.assignVehicle'))),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> _announce(BuildContext context) async {
    final title = TextEditingController();
    final body = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(ctx.t('store.announce'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          TextField(controller: title, decoration: InputDecoration(labelText: ctx.t('support.subject'))),
          const SizedBox(height: 12),
          TextField(controller: body, maxLines: 4, decoration: InputDecoration(labelText: ctx.t('support.message'), alignLabelWithHint: true)),
          const SizedBox(height: 18),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('support.send'))),
        ]),
      ),
    );
    if (ok == true && context.mounted && title.text.isNotEmpty) {
      final r = await guarded(context, () => context.api.post('/store/announcements', {'title': title.text, 'body': body.text}));
      if (r != null && context.mounted) toast(context, context.t('common.saved'));
    }
  }
}

IconData _typeIcon(String t) => switch (t) {
      'motorcycle' => Icons.two_wheeler_rounded,
      'van' => Icons.airport_shuttle_rounded,
      'truck' => Icons.local_shipping_rounded,
      'pickup' => Icons.fire_truck_rounded,
      _ => Icons.directions_car_rounded,
    };

class _VehiclesTab extends StatefulWidget {
  const _VehiclesTab();
  @override
  State<_VehiclesTab> createState() => _VehiclesTabState();
}

class _VehiclesTabState extends State<_VehiclesTab> {
  int _v = 0;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final canManage = context.watch<Session>().can('fleet.manage');
    return AsyncView<(List<FleetVehicle>, List<Map<String, dynamic>>)>(
      key: ValueKey(_v),
      loading: const SkeletonList(),
      load: () async {
        final r = await Future.wait([context.api.get('/store/fleet/vehicles'), context.api.get('/store/fleet/issues')]);
        return (r[0].list.map(FleetVehicle.new).toList(), r[1].list);
      },
      builder: (context, data, reload) {
        final (vehicles, issues) = data;
        final open = issues.where((i) => i['status'] != 'resolved').toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (canManage)
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: RC.accent),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVehicleScreen()));
                setState(() => _v++);
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(context.t('store.addVehicle')),
            ),
          if (open.isNotEmpty) ...[
            SectionTitle.flush('${context.t('store.issues')} · ${open.length}'),
            for (final i in open)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  color: RC.warnSoft,
                  child: Row(children: [
                    const Icon(Icons.build_circle_outlined, color: RC.warn),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [PlateBadge('${i['vehicle']?['plate_no'] ?? ''}'), const SizedBox(width: 8), Text(context.t('drv.kind.${i['kind']}'), style: const TextStyle(fontWeight: FontWeight.w600))]),
                      const SizedBox(height: 4),
                      Text('${i['description']}', style: const TextStyle(color: RC.text2)),
                      Text('${i['driver']?['user']?['name'] ?? ''} · ${context.t('drv.sev.${i['severity']}')}', style: const TextStyle(fontSize: 12, color: RC.text3)),
                    ])),
                    if (canManage)
                      TextButton(onPressed: () async {
                        final r = await guarded(context, () => context.api.put('/store/fleet/issues/${i['id']}', {'status': 'resolved', 'vehicle_status': 'available'}));
                        if (r != null) setState(() => _v++);
                      }, child: Text(context.t('store.resolved'))),
                  ]),
                ),
              ),
          ],
          SectionTitle.flush(context.t('store.vehicles')),
          for (final v in vehicles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: Row(children: [
                  Container(width: 48, height: 48, decoration: BoxDecoration(color: RC.surface2, borderRadius: BorderRadius.circular(10)), child: Icon(_typeIcon(v.type), color: RC.ink700)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Text('${v.make} ${v.model}', style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(width: 8), PlateBadge(v.plate)]),
                    const SizedBox(height: 4),
                    Text([context.t('vt.${v.type}'), if (v.year != null) '${v.year}', '${Fmt.number(v.odometer)} km', if (v.driverName != null) v.driverName!].join(' · '), style: const TextStyle(fontSize: 12.5, color: RC.text3)),
                    if (v.registrationExpiry != null && v.registrationExpiry!.difference(DateTime.now()).inDays < 45)
                      Text('${context.t('store.regExpires')} ${Fmt.date(v.registrationExpiry!, lang)}', style: const TextStyle(fontSize: 12, color: RC.warn)),
                  ])),
                  StatusChip(v.status),
                ]),
              ),
            ),
        ]);
      },
    );
  }
}

/// Adds a driver the store already employs. Drivers can also register themselves in the driver app and wait
/// for the platform's approval.
class AddDriverScreen extends StatefulWidget {
  const AddDriverScreen({super.key});
  @override
  State<AddDriverScreen> createState() => _AddDriverScreenState();
}

class _AddDriverScreenState extends State<AddDriverScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _license = TextEditingController();
  String? _phoneError;
  int? _vehicle;
  List<FleetVehicle> _vehicles = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    guarded(context, () async {
      final r = await context.api.get('/store/fleet/vehicles');
      if (mounted) setState(() => _vehicles = r.list.map(FleetVehicle.new).where((v) => v.driverName == null).toList());
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _password, _license]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final phone = libyanPhone(_phone.text);
    setState(() => _phoneError = phone == null ? context.t('phone.invalid') : null);
    if (!_form.currentState!.validate() || phone == null) return;
    setState(() => _busy = true);
    final ok = await guarded(context, () => context.api.post('/store/fleet/drivers', {
          'name': _name.text.trim(), 'phone': phone, 'password': _password.text,
          'license_no': _license.text.trim().isEmpty ? null : _license.text.trim(), 'fleet_vehicle_id': _vehicle,
        }));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('store.addDriver'))),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: RC.infoSoft, borderRadius: BorderRadius.circular(12)),
              child: Text(context.t('store.driverHint'), style: const TextStyle(color: RC.info, height: 1.6)),
            ),
            const SizedBox(height: 16),
            TextFormField(controller: _name, validator: (v) => (v ?? '').trim().isEmpty ? context.t('app.required') : null, decoration: InputDecoration(labelText: context.t('common.name'))),
            const SizedBox(height: 14),
            PhoneField(controller: _phone, error: _phoneError),
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              textDirection: TextDirection.ltr,
              validator: (v) => (v ?? '').length < 8 ? context.t('staff.min8') : null,
              decoration: InputDecoration(labelText: context.t('staff.password'), helperText: context.t('staff.passwordHint'), helperMaxLines: 2),
            ),
            const SizedBox(height: 14),
            TextFormField(controller: _license, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: '${context.t('store.license')} (${context.t('common.optional')})')),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              key: ValueKey(_vehicles.length),
              initialValue: _vehicle,
              isExpanded: true,
              decoration: InputDecoration(labelText: '${context.t('store.assignVehicle')} (${context.t('common.optional')})'),
              items: [for (final v in _vehicles) DropdownMenuItem(value: v.id, child: Text('${v.make} ${v.model} · ${v.plate}'))],
              onChanged: _vehicles.isEmpty ? null : (v) => setState(() => _vehicle = v),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
          ]),
        ),
      );
}

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});
  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _form = GlobalKey<FormState>();
  final _plate = TextEditingController();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _color = TextEditingController();
  String _type = 'pickup';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_plate, _make, _model, _year, _color]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await guarded(context, () => context.api.post('/store/fleet/vehicles', {
          'plate_no': _plate.text.trim(), 'type': _type, 'make': _make.text.trim(), 'model': _model.text.trim(),
          'year': int.tryParse(_year.text), 'color': _color.text.trim().isEmpty ? null : _color.text.trim(),
        }));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String key, {bool ltr = false, bool required = true, TextInputType? type, String? hint}) => TextFormField(
          controller: c,
          textDirection: ltr ? TextDirection.ltr : null,
          keyboardType: type,
          validator: required ? (v) => (v ?? '').trim().isEmpty ? context.t('app.required') : null : null,
          decoration: InputDecoration(labelText: context.t(key), hintText: hint),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.t('store.addVehicle'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(context.t('store.vehicleType'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in const ['pickup', 'van', 'car', 'motorcycle', 'truck'])
              ChoiceChip(
                avatar: Icon(_typeIcon(t), size: 18, color: _type == t ? Colors.white : RC.text2),
                label: Text(context.t('vt.$t')),
                selected: _type == t,
                labelStyle: TextStyle(color: _type == t ? Colors.white : RC.text2),
                onSelected: (_) => setState(() => _type = t),
              ),
          ]),
          const SizedBox(height: 16),
          field(_plate, 'store.plate', ltr: true, hint: '5-12345'),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: field(_make, 'account.make', ltr: true, hint: 'Toyota')),
            const SizedBox(width: 12),
            Expanded(child: field(_model, 'account.model', ltr: true, hint: 'Hilux')),
          ]),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: field(_year, 'account.year', type: TextInputType.number, required: false, hint: '2020')),
            const SizedBox(width: 12),
            Expanded(child: field(_color, 'store.color', required: false)),
          ]),
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
        ]),
      ),
    );
  }
}
