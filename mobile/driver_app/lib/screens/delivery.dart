import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../location_tracker.dart';

const _moving = {'picked_up', 'on_the_way'};

/// Starts (or resumes) sharing the position for a delivery that is under way.
void shareLocation(BuildContext context, Delivery d) {
  final o = d.order;
  final store = d.store ?? StoreRef(context.session.user?['store'] as Map<String, dynamic>? ?? const {});
  context.read<LocationTracker>().start(
        context.api,
        d.id,
        title: '${context.t('drv.onTheWay')} ${o?.number ?? ''}',
        text: context.t('drv.sharing'),
        from: store.lat == null ? null : LatLng(store.lat!, store.lng!),
        to: o == null ? null : LatLng(o.lat, o.lng),
      );
}

/// One assigned delivery: map, customer, items, and the next allowed action.
///   assigned → acknowledged → picked_up → on_the_way → delivered (customer code, or photo + note) | failed
class DeliveryScreen extends StatefulWidget {
  const DeliveryScreen({super.key, required this.deliveryId});
  final int deliveryId;
  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  int _v = 0;
  bool _busy = false;
  LatLng? _me;
  RoadRoute? _route;

  @override
  void initState() {
    super.initState();
    if (!context.api.isMock) {
      Geo.current().then((p) {
        if (mounted && p != null) setState(() => _me = p);
      });
    }
  }

  Future<bool> _run(Future<ApiResponse> Function() call) async {
    setState(() => _busy = true);
    final res = await guarded(context, call);
    if (!mounted) return false;
    if (res != null) {
      final d = Delivery(res.map);
      if (_moving.contains(d.status)) {
        shareLocation(context, d.order == null ? _current! : d);
      } else if (!d.isOpen) {
        context.read<LocationTracker>().stop();
      }
    }
    setState(() {
      _busy = false;
      if (res != null) _v++;
    });
    return res != null;
  }

  Delivery? _current;

  Future<void> _move(String path, [Map<String, dynamic>? body]) => _run(() => context.api.post('/driver/deliveries/${widget.deliveryId}/$path', body));

  Future<void> _complete(Order o) async {
    final r = await showModalBottomSheet<_Handover>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _HandoverSheet(order: o, needPhoto: _current?.store?.json['requires_delivery_photo'] == true, demoCode: _current?.json['demo_code'] as String?));
    if (r == null || !mounted) return;
    final done = await _run(() => context.api.upload('/driver/deliveries/${widget.deliveryId}/complete', fields: {
          'code': r.code, 'notes': r.notes, 'cash_collected': r.cash,
        }, files: {
          if (r.photos.isNotEmpty) 'proof_photo': r.photos,
        }));
    if (done && mounted) toast(context, context.t('st.delivered'));
  }

  Future<void> _fail() async {
    final r = await showModalBottomSheet<(String, String)>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const _FailSheet());
    if (r != null) await _move('fail', {'reason': r.$1, 'note': r.$2.isEmpty ? null : r.$2});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('common.details'))),
        body: AsyncView<Delivery>(
          key: ValueKey(_v),
          live: true,
          loading: const SkeletonList(height: 140),
          load: () async => _current = Delivery((await context.api.get('/driver/deliveries/${widget.deliveryId}')).map),
          builder: (context, d, _) => _body(context, d),
        ),
      );

  Widget _body(BuildContext context, Delivery d) {
    final lang = context.lang;
    final o = d.order!;
    final store = d.store;
    final tracker = context.watch<LocationTracker>();
    final moving = _moving.contains(d.status);
    final phone = '${o.customer?['phone'] ?? o.address['phone'] ?? ''}';
    final shop = store?.lat == null ? null : LatLng(store!.lat!, store.lng!);
    final home = LatLng(o.lat, o.lng);
    final me = tracker.deliveryId == d.id ? tracker.position ?? _me : _me;
    // Before pickup the road leads to the store, afterwards to the customer.
    final target = moving || shop == null ? home : shop;
    final from = me ?? (moving || target == shop ? null : shop);
    final road = !d.isOpen ? null : (from != null ? (from, target) : (shop == null ? null : (shop, home)));
    final (String? label, IconData? icon, VoidCallback? action) = switch (d.status) {
      'assigned' => (context.t('drv.ack'), Icons.thumb_up_alt_outlined, () => _move('acknowledge')),
      'acknowledged' || 'preparing' => (context.t('drv.pickedUp'), Icons.inventory_2_rounded, () => _move('status', {'status': 'picked_up'})),
      'picked_up' => (context.t('drv.onTheWay'), Icons.near_me_rounded, () => _move('status', {'status': 'on_the_way'})),
      'on_the_way' => (context.t('drv.deliver'), Icons.verified_rounded, () => _complete(o)),
      _ => (null, null, null),
    };
    const steps = ['assigned', 'acknowledged', 'picked_up', 'on_the_way', 'delivered'];
    final reached = {for (final e in d.events) e.to: e.at};

    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Row(children: [Mono(o.number, size: 15), const Spacer(), StatusChip(d.status)]),
          if (moving && tracker.blocked) ...[const SizedBox(height: 12), LocationBlockedBanner(delivery: d)],
          const SizedBox(height: 12),
          RabbishMap(
            key: ValueKey('map-$moving-${me != null}'),
            height: 270,
            pins: [
              if (shop != null) MapPin(point: shop, kind: 'store'),
              MapPin(point: home, kind: 'destination'),
              if (me != null && d.isOpen) MapPin(point: me, kind: 'driver'),
            ],
            road: road,
            onRoute: (r) => setState(() => _route = r),
          ),
          if (d.isOpen) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.t(target == home ? 'drv.toCustomer' : 'drv.toStore'), style: const TextStyle(color: RC.text3, fontSize: 12.5)),
                  Text(_route == null ? '${o.distanceKm > 0 ? o.distanceKm : '…'} ${context.t('common.km')}' : '${_route!.km.toStringAsFixed(1)} ${context.t('common.km')} · ${_route!.minutes} ${context.t('common.min')}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ]),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: RC.ink800, minimumSize: const Size(64, 48)),
                onPressed: () => openNavigation(target),
                icon: const Icon(Icons.directions_rounded, size: 20),
                label: Text(context.t('drv.navigate')),
              ),
            ]),
          ],
          _heading(context.t('drv.deliverTo')),
          Panel(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${o.customer?['name'] ?? o.address['name'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(o.addressLine, style: const TextStyle(color: RC.text2, height: 1.5)),
                  if ('${o.address['landmark'] ?? ''}'.isNotEmpty) Text('${o.address['landmark']}', style: const TextStyle(color: RC.text3, fontSize: 13)),
                  if (o.customerNote != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: RC.warnSoft, borderRadius: BorderRadius.circular(10)),
                      child: Text(o.customerNote!, style: const TextStyle(color: RC.warn)),
                    ),
                  ],
                ]),
              ),
              if (phone.isNotEmpty && d.isOpen) IconButton.filled(tooltip: context.t('common.call'), style: IconButton.styleFrom(backgroundColor: RC.good, minimumSize: const Size(48, 48)), onPressed: () => callPhone(phone), icon: const Icon(Icons.call_rounded)),
            ]),
          ),
          if (store != null) ...[
            _heading(context.t('drv.pickupFrom')),
            Panel(
              child: Row(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(color: RC.ink800, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.store_rounded, color: RC.accentBright, size: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(store.name(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                    if ('${store.json['address'] ?? ''}'.isNotEmpty) Text('${store.json['address']}', style: const TextStyle(color: RC.text2, fontSize: 13)),
                  ]),
                ),
                if (store.phone != null) IconButton(tooltip: context.t('common.call'), onPressed: () => callPhone(store.phone), icon: const Icon(Icons.call_outlined, size: 21)),
              ]),
            ),
          ],
          _heading(context.t('orders.items')),
          Panel(
            child: Column(children: [
              for (final it in o.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text('${it.title(lang)} × ${it.quantity}')),
                    if (it.oem != null) Mono(it.oem!, size: 11.5, color: RC.text3),
                  ]),
                ),
              const Divider(height: 22),
              Row(children: [
                Text(context.t('drv.collect'), style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(money(context, o.total), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19)),
              ]),
            ]),
          ),
          _heading(context.t('orders.timeline')),
          Panel(
            child: Timeline(steps: [
              for (final s in steps)
                if (d.status != 'failed' || s != 'delivered') (context.t('st.$s'), reached[s] == null ? '' : Fmt.time(reached[s]!, lang), reached.containsKey(s)),
              if (d.status == 'failed') (context.t('st.failed'), reached['failed'] == null ? '' : Fmt.time(reached['failed']!, lang), true),
            ]),
          ),
        ]),
      ),
      if (label != null)
        DecoratedBox(
          decoration: const BoxDecoration(color: RC.surface, border: Border(top: BorderSide(color: RC.line))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Row(children: [
                if (moving) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: RC.bad, minimumSize: const Size(56, 56)),
                    onPressed: _busy ? null : _fail,
                    child: Tooltip(message: context.t('drv.fail'), child: const Icon(Icons.report_gmailerrorred_rounded)),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: d.status == 'on_the_way' ? RC.good : RC.accent, minimumSize: const Size(64, 56)),
                    onPressed: _busy ? null : action,
                    icon: _busy ? const ButtonSpinner() : Icon(icon),
                    label: Text(label),
                  ),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }

  Widget _heading(String text) => Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)));
}

/// Shown while a delivery is under way but the phone does not share its location.
class LocationBlockedBanner extends StatelessWidget {
  const LocationBlockedBanner({super.key, required this.delivery});
  final Delivery delivery;

  @override
  Widget build(BuildContext context) => Panel(
        color: RC.warnSoft,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 8),
        child: Row(children: [
          const Icon(Icons.location_off_rounded, color: RC.warn),
          const SizedBox(width: 12),
          Expanded(child: Text(context.t('drv.gpsOff'), style: const TextStyle(color: RC.warn, fontWeight: FontWeight.w600, height: 1.5))),
          TextButton(
            onPressed: () async {
              final tracker = context.read<LocationTracker>();
              shareLocation(context, delivery);
              await Future<void>.delayed(const Duration(milliseconds: 600));
              if (tracker.blocked) await tracker.openSettings();
            },
            child: Text(context.t('drv.gpsFix')),
          ),
        ]),
      );
}

typedef _Handover = ({String? code, String? notes, int cash, List<UploadFile> photos});

/// Proof of delivery: the customer's code, or a photo with a note when they do not have it.
class _HandoverSheet extends StatefulWidget {
  const _HandoverSheet({required this.order, required this.needPhoto, this.demoCode});
  final Order order;

  /// Sent by the in-app demo data only: a real driver never sees the customer's code.
  final String? demoCode;

  /// This store wants the code AND a photo on every delivery.
  final bool needPhoto;
  @override
  State<_HandoverSheet> createState() => _HandoverSheetState();
}

class _HandoverSheetState extends State<_HandoverSheet> {
  final _code = TextEditingController();
  final _notes = TextEditingController();
  late final _cash = TextEditingController(text: _lyd(widget.order.total));
  List<UploadFile> _photos = [];
  bool _noCode = false;
  String? _error;

  static String _lyd(int dirhams) => dirhams % 1000 == 0 ? '${dirhams ~/ 1000}' : (dirhams / 1000).toStringAsFixed(dirhams % 10 == 0 ? 2 : 3);

  @override
  void dispose() {
    _code.dispose();
    _notes.dispose();
    _cash.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _code.text.trim();
    final ok = _noCode ? _photos.isNotEmpty && _notes.text.trim().isNotEmpty : code.length == 6 && (!widget.needPhoto || _photos.isNotEmpty);
    if (!ok) return setState(() => _error = context.t(_noCode || code.length != 6 ? 'drv.needProof' : 'drv.needPhoto'));
    final _Handover r = (
      code: _noCode ? null : code,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      cash: ((double.tryParse(_cash.text.trim()) ?? 0) * 1000).round(),
      photos: _photos,
    );
    Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.t('drv.deliver'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(context.t(_noCode ? 'drv.noCodeSub' : 'drv.codeHint'), style: const TextStyle(color: RC.text2, height: 1.5)),
          const SizedBox(height: 16),
          if (!_noCode)
            CodeField(controller: _code, error: _error != null, onCompleted: (_) => setState(() => _error = null)),
          if (!_noCode && widget.demoCode != null && context.api.isMock)
            Align(alignment: AlignmentDirectional.centerStart, child: Padding(padding: const EdgeInsets.only(top: 12), child: TestCodeButton(widget.demoCode!, onTap: () => _code.text = widget.demoCode!))),
          if (_noCode || widget.needPhoto) ...[
            const SizedBox(height: 4),
            PhotoGrid(files: _photos, max: 1, addLabel: context.t('drv.takePhoto'), onChanged: (l) => setState(() => _photos = l)),
          ],
          if (_noCode) ...[
            const SizedBox(height: 14),
            TextField(controller: _notes, maxLength: 500, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: context.t('drv.receiverNote'), counterText: '', alignLabelWithHint: true)),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _cash,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
            decoration: InputDecoration(labelText: context.t('drv.cashCollected'), suffixText: context.i18n.isAr ? 'د.ل' : 'LYD', helperText: '${context.t('drv.collect')}: ${money(context, widget.order.total)}'),
          ),
          if (_error != null) ...[const SizedBox(height: 12), ErrorBox(_error!)],
          const SizedBox(height: 18),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: RC.good), onPressed: _submit, child: Text(context.t('common.confirm'))),
          if (!widget.needPhoto)
            TextButton(
              onPressed: () => setState(() {
                _noCode = !_noCode;
                _error = null;
              }),
              child: Text(context.t(_noCode ? 'drv.haveCode' : 'drv.noCodeAsk')),
            ),
        ]),
      );
}

class _FailSheet extends StatefulWidget {
  const _FailSheet();
  @override
  State<_FailSheet> createState() => _FailSheetState();
}

class _FailSheetState extends State<_FailSheet> {
  String? _reason;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.t('drv.fail'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          for (final r in const ['customer_unreachable', 'wrong_address', 'refused', 'vehicle_issue', 'other']) OptionRow(label: context.t('fr.$r'), selected: _reason == r, onTap: () => setState(() => _reason = r)),
          const SizedBox(height: 10),
          TextField(controller: _note, maxLength: 500, decoration: InputDecoration(labelText: '${context.t('common.notes')} (${context.t('common.optional')})', counterText: '')),
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: RC.bad),
            onPressed: _reason == null ? null : () => Navigator.pop(context, (_reason!, _note.text.trim())),
            child: Text(context.t('common.confirm')),
          ),
        ]),
      );
}

/// Single-choice row with a radio mark.
class OptionRow extends StatelessWidget {
  const OptionRow({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        selected: selected,
        selectedColor: RC.text1,
        leading: Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: selected ? RC.accent : RC.ink300),
        title: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
        onTap: onTap,
      );
}
