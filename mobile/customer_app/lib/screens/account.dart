import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../customer_data.dart';
import 'addresses.dart';
import 'shell.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CustomerData>();
    final unread = context.watch<PushService>().unread;
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final rows = <(IconData, String, String?, Widget)>[
      (Icons.directions_car_outlined, 'account.garage', data.car?.label(context.lang), const GarageScreen()),
      (Icons.place_outlined, 'account.addresses', data.address?.label, const AddressesScreen()),
      (Icons.forum_outlined, 'account.support', null, TicketsScreen(newTicket: (_) => const NewTicketScreen(kind: 'inquiry'))),
      (Icons.notifications_none_rounded, 'common.notifications', unread > 0 ? '$unread' : null, NotificationsScreen(onOpen: (d) => openNotification(context, d))),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('tab.account'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        ProfileHeader(subtitle: context.watch<Session>().user?['email'] as String?, onTap: () => open(const EditProfileScreen())),
        const SizedBox(height: 14),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, (icon, key, value, screen)) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(icon, color: RC.text2, size: 22),
                title: Text(context.t(key), style: const TextStyle(fontWeight: FontWeight.w500)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (value != null) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RC.text3, fontSize: 13))),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded, color: RC.ink200),
                ]),
                onTap: () => open(screen),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        const AccountFooter(),
        if (context.api.isMock) const Padding(padding: EdgeInsets.only(top: 20), child: Center(child: DemoBanner())),
      ]),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _user = context.session.user ?? const <String, dynamic>{};
  late final _name = TextEditingController(text: '${_user['name'] ?? ''}');
  late final _email = TextEditingController(text: '${_user['email'] ?? ''}');
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final session = context.session;
    final ok = await guarded(context, () async {
      await context.api.put('/customer/profile', {'name': _name.text.trim(), 'email': _email.text.trim().isEmpty ? null : _email.text.trim()});
      await session.refresh();
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok == true) {
      toast(context, context.t('common.saved'));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('acc.profile'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Avatar(name: _name.text, url: _user['avatar'] as String?, size: 92)),
          const SizedBox(height: 22),
          TextField(controller: _name, textCapitalization: TextCapitalization.words, decoration: InputDecoration(labelText: context.t('common.name'))),
          const SizedBox(height: 14),
          TextField(
            controller: _email,
            // The address of a linked Google account is managed by Google.
            enabled: _user['google_linked'] != true,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: '${context.t('common.email')} (${context.t('common.optional')})'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: TextEditingController(text: '${_user['phone'] ?? ''}'),
            enabled: false,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: context.t('common.phone'), suffixIcon: const Icon(Icons.verified_rounded, color: RC.good)),
          ),
          const SizedBox(height: 22),
          FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
        ]),
      );
}

class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CustomerData>();
    Future<void> change(Future<void> Function() call) => guarded(context, () async {
          await call();
          await data.load();
        });
    return Scaffold(
      appBar: AppBar(title: Text(context.t('account.garage'))),
      body: Column(children: [
        Expanded(
          child: data.cars.isEmpty
              ? EmptyState(icon: Icons.directions_car_outlined, title: context.t('home.addCar'), subtitle: context.t('home.addCarSub'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: data.cars.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final c = data.cars[i];
                    return Panel(
                      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
                      onTap: c.isDefault ? null : () => change(() => context.api.put('/customer/vehicles/${c.id}', {'is_default': true})),
                      child: Row(children: [
                        Icon(c.isDefault ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: c.isDefault ? RC.accent : RC.ink300),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.label(context.lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (c.engineCode != null) Mono(c.engineCode!, size: 12, color: RC.text3),
                          ]),
                        ),
                        if (c.isDefault) StatusChip('active', label: context.t('account.default')),
                        IconButton(tooltip: context.t('common.delete'), onPressed: () => change(() => context.api.delete('/customer/vehicles/${c.id}')), icon: const Icon(Icons.delete_outline_rounded, color: RC.text3)),
                      ]),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVehicleScreen())),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.t('account.addVehicle')),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Make → model → year → engine.
class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});
  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  List<Map<String, dynamic>> _makes = [], _models = [], _engines = [];
  int? _make, _model, _engine, _year;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _fetch('/catalog/makes', (l) => _makes = l);
  }

  Future<void> _fetch(String path, void Function(List<Map<String, dynamic>>) set) async {
    try {
      final r = await context.api.get(path);
      if (mounted) setState(() => set(r.list));
    } on ApiException catch (e) {
      if (mounted) toast(context, e.display);
    }
  }

  void _pickMake(int? id) {
    setState(() {
      _make = id;
      _model = _engine = _year = null;
      _models = _engines = [];
    });
    if (id != null) _fetch('/catalog/makes/$id/models', (l) => _models = l);
  }

  void _pickModel(int? id) {
    setState(() {
      _model = id;
      _engine = null;
      _engines = [];
    });
    if (id != null) _fetch('/catalog/models/$id/engines', (l) => _engines = l);
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final data = context.read<CustomerData>();
    final ok = await guarded(context, () async {
      await context.api.post('/customer/vehicles', {'vehicle_model_id': _model, 'year': _year, 'engine_id': _engine, 'is_default': true});
      await data.load();
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok == true) Navigator.pop(context, true);
  }

  Widget _select(String key, int? value, List<(int, String)> items, ValueChanged<int?>? onChanged, {bool optional = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: DropdownButtonFormField<int>(
          // Recreated when its options change, so a selection of the previous make never lingers.
          key: ValueKey('$key-${items.length}-$value'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: optional ? '${context.t(key)} (${context.t('common.optional')})' : context.t(key)),
          items: [for (final (id, label) in items) DropdownMenuItem(value: id, child: Text(label))],
          onChanged: items.isEmpty ? null : onChanged,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final i18n = context.i18n;
    final from = (_models.where((m) => m['id'] == _model).firstOrNull?['year_from'] as int?) ?? 1995;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('account.addVehicle'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _select('account.make', _make, [for (final m in _makes) (m['id'] as int, i18n.pick(m, 'name'))], _pickMake),
        _select('account.model', _model, [for (final m in _models) (m['id'] as int, i18n.pick(m, 'name'))], _pickModel),
        _select('account.year', _year, _model == null ? const [] : [for (var y = DateTime.now().year + 1; y >= from; y--) (y, '$y')], (v) => setState(() => _year = v)),
        _select('account.engine', _engine, [for (final e in _engines) (e['id'] as int, '${e['code']} · ${((e['displacement_cc'] as num? ?? 0) / 1000).toStringAsFixed(1)}L ${e['fuel']}')], (v) => setState(() => _engine = v), optional: true),
        const SizedBox(height: 10),
        FilledButton(onPressed: _busy || _model == null || _year == null ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
      ]),
    );
  }
}

/// Ask about a part, report an order problem, or write to a store.
class NewTicketScreen extends StatefulWidget {
  const NewTicketScreen({super.key, required this.kind, this.orderId, this.partId, this.subject});
  final String kind;
  final int? orderId;
  final int? partId;
  final String? subject;
  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  final _form = GlobalKey<FormState>();
  late String _kind = widget.kind;
  late final _subject = TextEditingController(text: widget.subject ?? '');
  final _body = TextEditingController();
  int? _storeId;
  bool _busy = false;

  /// Opened from the messages list: nothing says which store it is for, so ask.
  bool get _needsStore => widget.orderId == null && widget.partId == null;
  late final Future<List<Map<String, dynamic>>> _stores = _needsStore ? context.api.get('/catalog/stores', query: {'per_page': 100}).then((r) => r.list) : Future.value(const []);

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final res = await guarded(context, () => context.api.post('/customer/tickets', {
          'kind': _kind, 'subject': _subject.text.trim(), 'body': _body.text.trim(),
          'order_id': widget.orderId, 'part_id': widget.partId, 'store_id': _storeId,
        }));
    if (!mounted) return;
    setState(() => _busy = false);
    if (res != null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TicketThreadScreen(id: res.map['id'] as int, title: _subject.text)));
    }
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) => (v ?? '').trim().isEmpty ? context.t('app.required') : null;
    final kinds = [if (widget.orderId != null) 'order_problem' else 'inquiry', 'general'];
    return Scaffold(
      appBar: AppBar(title: Text(context.t('support.new'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, children: [
            for (final k in kinds)
              ChoiceChip(
                label: Text(context.t('support.kind.$k')),
                selected: _kind == k,
                labelStyle: TextStyle(color: _kind == k ? Colors.white : RC.text2, fontWeight: FontWeight.w500),
                onSelected: (_) => setState(() => _kind = k),
              ),
          ]),
          const SizedBox(height: 16),
          if (_needsStore) ...[
            FutureBuilder(
              future: _stores,
              builder: (context, snap) => DropdownButtonFormField<int>(
                isExpanded: true,
                decoration: InputDecoration(labelText: context.t('part.store')),
                items: [for (final s in snap.data ?? const <Map<String, dynamic>>[]) DropdownMenuItem(value: s['id'] as int, child: Text(context.i18n.pick(s, 'name'), overflow: TextOverflow.ellipsis))],
                validator: (v) => v == null ? context.t('app.required') : null,
                onChanged: (v) => _storeId = v,
              ),
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(controller: _subject, validator: required, decoration: InputDecoration(labelText: context.t('support.subject'))),
          const SizedBox(height: 14),
          TextFormField(controller: _body, validator: required, minLines: 5, maxLines: 8, decoration: InputDecoration(labelText: context.t('support.message'), alignLabelWithHint: true)),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _busy ? null : _send, icon: const Icon(Icons.send_rounded, size: 19), label: Text(context.t('support.send'))),
        ]),
      ),
    );
  }
}
