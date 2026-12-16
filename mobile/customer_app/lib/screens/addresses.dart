import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../customer_data.dart';

/// Bottom sheet to switch the delivery address. Returns true when it changed.
Future<bool> chooseAddress(BuildContext context) async {
  final data = context.read<CustomerData>();
  if (data.addresses.isEmpty) return await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const AddressEditor())) ?? false;
  final picked = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 12), children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(c.t('checkout.address'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
        for (final a in data.addresses)
          ListTile(
            leading: Icon(a.id == data.address?.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: a.id == data.address?.id ? RC.accent : RC.ink300),
            title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(a.line),
            onTap: () => Navigator.pop(c, a.id),
          ),
        ListTile(leading: const Icon(Icons.add_location_alt_outlined, color: RC.accentInk), title: Text(c.t('account.addAddress'), style: const TextStyle(color: RC.accentInk, fontWeight: FontWeight.w600)), onTap: () => Navigator.pop(c, 0)),
      ]),
    ),
  );
  if (picked == null || !context.mounted) return false;
  if (picked == 0) return await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const AddressEditor())) ?? false;
  if (picked == data.address?.id) return false;
  final ok = await guarded(context, () async {
    await context.api.put('/customer/addresses/$picked', {'is_default': true});
    await data.load();
    return true;
  });
  return ok ?? false;
}

class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CustomerData>();
    void edit([Address? a]) => Navigator.push(context, MaterialPageRoute(builder: (_) => AddressEditor(address: a)));
    return Scaffold(
      appBar: AppBar(title: Text(context.t('account.addresses'))),
      body: Column(children: [
        Expanded(
          child: data.addresses.isEmpty
              ? EmptyState(icon: Icons.add_location_alt_outlined, title: context.t('addr.empty'), subtitle: context.t('addr.emptySub'))
              : RefreshIndicator(
                  onRefresh: data.load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: data.addresses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final a = data.addresses[i];
                      return Panel(
                        onTap: () => edit(a),
                        child: Row(children: [
                          Container(width: 42, height: 42, decoration: BoxDecoration(color: RC.accentSoft, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.place_outlined, color: RC.accentInk)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(a.line, style: const TextStyle(color: RC.text2, fontSize: 13, height: 1.5)),
                            ]),
                          ),
                          if (a.isDefault) StatusChip('active', label: context.t('account.default')),
                          const SizedBox(width: 6),
                          const Icon(Icons.edit_outlined, size: 18, color: RC.text3),
                        ]),
                      );
                    },
                  ),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: edit, icon: const Icon(Icons.add_rounded), label: Text(context.t('account.addAddress')))),
          ),
        ),
      ]),
    );
  }
}

/// Add or edit an address. The map point comes first: it decides the delivery fee and where the driver goes.
/// Pops with true when saved.
class AddressEditor extends StatefulWidget {
  const AddressEditor({super.key, this.address});
  final Address? address;
  @override
  State<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<AddressEditor> {
  final _form = GlobalKey<FormState>();
  late final Map<String, dynamic> _a = widget.address?.json ?? const {};
  late final _label = TextEditingController(text: '${_a['label'] ?? context.t('addr.home')}');
  late final _district = TextEditingController(text: '${_a['district'] ?? ''}');
  late final _street = TextEditingController(text: '${_a['street'] ?? ''}');
  late final _landmark = TextEditingController(text: '${_a['landmark'] ?? ''}');
  late String _city = '${_a['city'] ?? 'طرابلس'}';
  late LatLng? _point = widget.address?.lat == null ? null : LatLng(widget.address!.lat!, widget.address!.lng!);
  late bool _default = widget.address?.isDefault ?? true;
  bool _busy = false;
  bool _missing = false;

  @override
  void dispose() {
    for (final c in [_label, _district, _street, _landmark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final p = await MapPickerScreen.open(context, initial: _point ?? Geo.cityCenter(_city), locate: _point == null);
    if (p == null || !mounted) return;
    setState(() {
      _point = p;
      _missing = false;
      _city = Geo.nearestCity(p) ?? _city;
    });
  }

  Future<void> _save() async {
    final ok = _form.currentState!.validate();
    if (_point == null) return setState(() => _missing = true);
    if (!ok) return;
    setState(() => _busy = true);
    String? v(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final body = {'label': v(_label), 'city': _city, 'district': v(_district), 'street': v(_street), 'landmark': v(_landmark), 'lat': _point!.latitude, 'lng': _point!.longitude, 'is_default': _default};
    final data = context.read<CustomerData>();
    final done = await guarded(context, () async {
      final id = widget.address?.id;
      id == null ? await context.api.post('/customer/addresses', body) : await context.api.put('/customer/addresses/$id', body);
      await data.load();
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (done == true) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    if (!await confirmDialog(context, title: context.t('addr.delete'), action: context.t('common.delete'), danger: true) || !mounted) return;
    final data = context.read<CustomerData>();
    final done = await guarded(context, () async {
      await context.api.delete('/customer/addresses/${widget.address!.id}');
      await data.load();
      return true;
    });
    if (done == true && mounted) Navigator.pop(context, true);
  }

  Widget _field(TextEditingController c, String key, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: required ? context.t(key) : '${context.t(key)} (${context.t('common.optional')})'),
          validator: required ? (v) => (v ?? '').trim().isEmpty ? context.t('app.required') : null : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final labels = ['addr.home', 'addr.work', 'addr.other'].map(context.t).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(widget.address == null ? 'account.addAddress' : 'addr.edit')),
        actions: [if (widget.address != null) IconButton(tooltip: context.t('common.delete'), icon: const Icon(Icons.delete_outline_rounded, color: RC.bad), onPressed: _delete)],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Text(context.t('addr.location'), style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_point == null)
            OutlinedButton.icon(
              onPressed: _pick,
              style: OutlinedButton.styleFrom(backgroundColor: RC.surface, minimumSize: const Size.fromHeight(120), side: BorderSide(color: _missing ? RC.bad : RC.lineStrong)),
              icon: const Icon(Icons.add_location_alt_outlined, color: RC.accentInk, size: 28),
              label: Text(context.t('app.pickLocation')),
            )
          else ...[
            PlacePreview(_point!, height: 170, onTap: _pick),
            Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: _pick, icon: const Icon(Icons.edit_location_alt_outlined, size: 18), label: Text(context.t('app.changeLocation')))),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 18),
            child: Text(context.t(_missing ? 'addr.needLocation' : 'addr.locationHint'), style: TextStyle(fontSize: 12.5, color: _missing ? RC.bad : RC.text3)),
          ),
          Wrap(spacing: 8, children: [
            for (final l in labels)
              ChoiceChip(
                label: Text(l),
                selected: _label.text == l,
                labelStyle: TextStyle(color: _label.text == l ? Colors.white : RC.text2, fontWeight: FontWeight.w500),
                onSelected: (_) => setState(() => _label.text = l),
              ),
          ]),
          const SizedBox(height: 14),
          CityField(value: _city, onChanged: (v) => setState(() => _city = v)),
          const SizedBox(height: 14),
          _field(_district, 'account.district', required: true),
          _field(_street, 'account.street'),
          _field(_landmark, 'addr.landmark'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _default,
            activeTrackColor: RC.accent,
            onChanged: widget.address?.isDefault == true ? null : (v) => setState(() => _default = v),
            title: Text(context.t('addr.default')),
          ),
          const SizedBox(height: 14),
          FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
        ]),
      ),
    );
  }
}
