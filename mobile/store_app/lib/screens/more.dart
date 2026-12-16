import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'shell.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    final owner = s.role == 'owner';
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final rows = <(IconData, String, Widget)>[
      if (s.can('support.reply')) (Icons.forum_outlined, 'store.support', const TicketsScreen()),
      if (s.can('finance.view')) (Icons.account_balance_wallet_outlined, 'store.finance', const FinanceScreen()),
      if (s.can('staff.manage')) (Icons.badge_outlined, 'store.staff', const StaffScreen()),
      if (s.can('store.settings')) (Icons.storefront_outlined, 'store.settings', const StoreSettingsScreen()),
    ];
    return Scaffold(
      appBar: StoreHeader(title: context.t('store.more')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        ProfileHeader(subtitle: context.t('role.${s.role ?? 'owner'}')),
        if (owner && s.subscription != null) const Padding(padding: EdgeInsets.only(top: 12), child: SubscriptionCard()),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final (i, (icon, key, screen)) in rows.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Icon(icon, color: RC.text2, size: 22),
                  title: Text(context.t(key), style: const TextStyle(fontWeight: FontWeight.w500)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: RC.ink200),
                  onTap: () => open(screen),
                ),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 12),
        AccountFooter(owner: owner, canDelete: owner),
      ]),
    );
  }
}

/// What customers see about the store, where drivers pick up, and how delivery is priced.
class StoreSettingsScreen extends StatelessWidget {
  const StoreSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('store.settings'))),
        body: AsyncView<Map<String, dynamic>>(
          load: () async => (await context.api.get('/store/settings')).map,
          builder: (context, store, _) => _SettingsForm(store: store),
        ),
      );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm({required this.store});
  final Map<String, dynamic> store;
  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _form = GlobalKey<FormState>();
  late final Map<String, dynamic> _s = widget.store;
  late final _nameAr = TextEditingController(text: '${_s['name_ar'] ?? ''}');
  late final _nameEn = TextEditingController(text: '${_s['name_en'] ?? ''}');
  late final _phone = TextEditingController(text: '${_s['phone'] ?? ''}');
  late final _address = TextEditingController(text: '${_s['address'] ?? ''}');
  late final _base = TextEditingController(text: _lyd(_s['delivery_base_fee']));
  late final _perKm = TextEditingController(text: _lyd(_s['delivery_per_km_fee']));
  late final _window = TextEditingController(text: '${_s['cancellation_window_min'] ?? 15}');
  late LatLng? _point = StoreRef(_s).lat == null ? null : LatLng(StoreRef(_s).lat!, StoreRef(_s).lng!);
  late bool _photo = _s['requires_delivery_photo'] == true;
  bool _busy = false;

  static String _lyd(dynamic dirhams) {
    final v = (num.tryParse('$dirhams') ?? 0) / 1000;
    return v == v.roundToDouble() ? '${v.round()}' : '$v';
  }

  static int _dirhams(TextEditingController c) => ((double.tryParse(c.text.trim()) ?? 0) * 1000).round();

  @override
  void dispose() {
    for (final c in [_nameAr, _nameEn, _phone, _address, _base, _perKm, _window]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final p = await MapPickerScreen.open(context, initial: _point ?? Geo.cityCenter('${_s['city']}'), locate: _point == null);
    if (p != null && mounted) setState(() => _point = p);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final session = context.session;
    final ok = await guarded(context, () async {
      await context.api.put('/store/settings', {
        'name_ar': _nameAr.text.trim(), 'name_en': _nameEn.text.trim(), 'phone': _phone.text.trim(), 'address': _address.text.trim(),
        if (_point != null) ...{'lat': _point!.latitude, 'lng': _point!.longitude},
        'delivery_base_fee': _dirhams(_base), 'delivery_per_km_fee': _dirhams(_perKm),
        'cancellation_window_min': int.tryParse(_window.text) ?? 15, 'requires_delivery_photo': _photo,
      });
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
  Widget build(BuildContext context) {
    String? required(String? v) => (v ?? '').trim().isEmpty ? context.t('app.required') : null;
    final currency = context.i18n.isAr ? 'د.ل' : 'LYD';
    Widget field(TextEditingController c, String label, {TextInputType? type, String? suffix, bool ltr = false}) => TextFormField(
          controller: c,
          validator: required,
          keyboardType: type,
          textDirection: ltr ? TextDirection.ltr : null,
          decoration: InputDecoration(labelText: context.t(label), suffixText: suffix),
        );
    const number = TextInputType.numberWithOptions(decimal: true);
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        field(_nameAr, 'app.storeAr'),
        const SizedBox(height: 14),
        field(_nameEn, 'app.storeEnShort', ltr: true),
        const SizedBox(height: 14),
        field(_phone, 'common.phone', type: TextInputType.phone, ltr: true),
        const SizedBox(height: 14),
        field(_address, 'app.address'),
        const SizedBox(height: 14),
        if (_point == null)
          OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.add_location_alt_outlined), label: Text(context.t('app.pickLocation')))
        else ...[
          PlacePreview(_point!, kind: 'store', height: 160, onTap: _pick),
          Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: _pick, icon: const Icon(Icons.edit_location_alt_outlined, size: 18), label: Text(context.t('app.changeLocation')))),
        ],
        Padding(padding: const EdgeInsets.only(top: 18, bottom: 12), child: Text(context.t('store.deliveryFees'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        Row(children: [
          Expanded(child: field(_base, 'store.baseFee', type: number, suffix: currency)),
          const SizedBox(width: 12),
          Expanded(child: field(_perKm, 'store.perKm', type: number, suffix: currency)),
        ]),
        const SizedBox(height: 14),
        field(_window, 'store.cancelWindow', type: TextInputType.number, suffix: context.t('common.min')),
        const SizedBox(height: 6),
        SwitchListTile(contentPadding: EdgeInsets.zero, value: _photo, activeTrackColor: RC.accent, onChanged: (v) => setState(() => _photo = v), title: Text(context.t('store.needPhoto'))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
      ]),
    );
  }
}

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  Future<void> _settle(BuildContext context, Map<String, dynamic> c, Future<void> Function() reload) async {
    final name = '${c['driver']?['user']?['name'] ?? ''}';
    final yes = await confirmDialog(context, title: '${context.t('store.settleAsk')} $name', body: money(context, c['amount'] as int), action: context.t('store.settle'));
    if (!yes || !context.mounted) return;
    final ok = await guarded(context, () => context.api.post('/store/finance/cash/driver/${c['collected_by_driver_id']}/settle'));
    if (ok != null) await reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('store.finance'))),
        body: AsyncView<(Map<String, dynamic>, List<Map<String, dynamic>>)>(
          live: true,
          loading: const SkeletonList(),
          load: () async {
            final r = await Future.wait([context.api.get('/store/finance/summary'), context.api.get('/store/finance/cash')]);
            return (r[0].map, r[1].list);
          },
          builder: (context, data, reload) {
            final (s, cash) = data;
            String m(String key) => money(context, s[key] as int);
            return RefreshIndicator(
              onRefresh: reload,
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                Text(context.t('store.last30'), style: const TextStyle(color: RC.text3)),
                const SizedBox(height: 10),
                KpiTile(hero: true, label: context.t('store.net'), value: m('net_revenue'), icon: Icons.trending_up_rounded),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: KpiTile(label: context.t('store.grossSales'), value: m('gross_sales'))),
                  const SizedBox(width: 10),
                  Expanded(child: KpiTile(label: context.t('store.deliveryFees'), value: m('delivery_fees'))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: KpiTile(label: context.t('store.commission'), value: '− ${m('commission')}')),
                  const SizedBox(width: 10),
                  Expanded(child: KpiTile(label: context.t('store.unpaid'), value: m('unpaid'))),
                ]),
                Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(context.t('store.cashWithDrivers'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                if (cash.isEmpty) Panel(child: Text(context.t('store.noCash'), style: const TextStyle(color: RC.text3))),
                for (final c in cash)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
                      child: Row(children: [
                        Avatar(name: '${c['driver']?['user']?['name'] ?? ''}'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${c['driver']?['user']?['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${money(context, c['amount'] as int)} · ${c['orders']} ${context.t('store.ordersUnit')}', style: const TextStyle(color: RC.text2, fontSize: 13)),
                          ]),
                        ),
                        TextButton(onPressed: () => _settle(context, c, reload), child: Text(context.t('store.settle'))),
                      ]),
                    ),
                  ),
              ]),
            );
          },
        ),
      );
}

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  Future<void> _remove(BuildContext context, Map<String, dynamic> s, Future<void> Function() reload) async {
    final yes = await confirmDialog(context, title: '${context.t('staff.removeAsk')} ${(s['user'] as Map)['name']}', body: context.t('staff.removeBody'), action: context.t('staff.remove'), danger: true);
    if (!yes || !context.mounted) return;
    final ok = await guarded(context, () => context.api.delete('/store/staff/${s['id']}'));
    if (ok != null) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final owner = session.role == 'owner';
    return Scaffold(
      appBar: AppBar(title: Text(context.t('store.staff'))),
      body: AsyncView<List<Map<String, dynamic>>>(
        loading: const SkeletonList(height: 76),
        load: () async => (await context.api.get('/store/staff')).list,
        builder: (context, list, reload) => Column(children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final s = list[i];
                final u = s['user'] as Map<String, dynamic>;
                final me = u['id'] == session.user?['id'];
                final editable = !me && s['role'] != 'owner' && (owner || s['role'] != 'manager');
                return Panel(
                  padding: EdgeInsetsDirectional.fromSTEB(14, 12, editable ? 4 : 14, 12),
                  child: Row(children: [
                    Avatar(name: '${u['name']}'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(me ? '${u['name']} (${context.t('staff.you')})' : '${u['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Mono('${u['phone']}', size: 12.5, color: RC.text3),
                      ]),
                    ),
                    StatusChip('accepted', label: context.t('role.${s['role']}')),
                    if (editable) IconButton(tooltip: context.t('staff.remove'), icon: const Icon(Icons.person_remove_outlined, size: 20, color: RC.text3), onPressed: () => _remove(context, s, reload)),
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
                  onPressed: () async {
                    final added = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => AddStaffScreen(owner: owner)));
                    if (added == true) await reload();
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(context.t('staff.add')),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class AddStaffScreen extends StatefulWidget {
  const AddStaffScreen({super.key, required this.owner});

  /// Only the owner may appoint managers.
  final bool owner;
  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  late String _role = 'sales';
  String? _phoneError;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final phone = libyanPhone(_phone.text);
    setState(() => _phoneError = phone == null ? context.t('phone.invalid') : null);
    if (!_form.currentState!.validate() || phone == null) return;
    setState(() => _busy = true);
    final ok = await guarded(context, () => context.api.post('/store/staff', {'name': _name.text.trim(), 'phone': phone, 'password': _password.text, 'role': _role}));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('staff.add'))),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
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
            const SizedBox(height: 20),
            Text(context.t('store.role'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (final r in [if (widget.owner) 'manager', 'sales', 'inventory'])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  color: _role == r ? RC.accentSoft : null,
                  onTap: () => setState(() => _role = r),
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Icon(_role == r ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: _role == r ? RC.accent : RC.ink300),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(context.t('role.$r'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(context.t('staff.about.$r'), style: const TextStyle(fontSize: 12.5, color: RC.text2, height: 1.5)),
                      ]),
                    ),
                  ]),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
          ]),
        ),
      );
}
