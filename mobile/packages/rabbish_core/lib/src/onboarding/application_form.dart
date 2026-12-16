import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../api_client.dart';
import '../brand.dart';
import '../format.dart';
import '../geo.dart';
import '../i18n.dart';
import '../map_view.dart';
import '../photos.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

/// Join request for store owners and drivers: three short steps, then the admin reviews it.
class ApplicationFormScreen extends StatefulWidget {
  const ApplicationFormScreen({super.key, this.previous});

  /// Data of a rejected request, to correct instead of typing everything again.
  final Map<String, dynamic>? previous;

  @override
  State<ApplicationFormScreen> createState() => _ApplicationFormScreenState();
}

class _ApplicationFormScreenState extends State<ApplicationFormScreen> {
  static const _steps = 3;
  final _forms = List.generate(_steps, (_) => GlobalKey<FormState>());
  final _scroll = ScrollController();
  int _step = 0;
  bool _busy = false;
  String? _error;

  late final bool _store = context.api.app == 'store';
  late final Map<String, TextEditingController> _c;
  String _city = 'طرابلس';
  LatLng? _point;
  bool _pointMissing = false;
  DateTime? _expiry;
  bool _ownVehicle = false;
  String _vehicleType = 'car';
  int? _storeId;
  int? _planId;
  List<UploadFile> _docs = const [];
  late final Future<List<Map<String, dynamic>>> _plans = context.api.get('/plans', query: {'audience': _store ? 'store' : 'driver'}).then((r) => r.list);
  late final Future<List<Map<String, dynamic>>> _stores = _store ? Future.value(const []) : context.api.get('/catalog/stores', query: {'per_page': 100}).then((r) => r.list);

  @override
  void initState() {
    super.initState();
    final p = widget.previous ?? const {};
    String v(String k) => '${p[k] ?? ''}';
    _c = {
      for (final k in ['name_ar', 'name_en', 'address', 'commercial_reg_no', 'license_no', 'vehicle_make', 'vehicle_model', 'plate_no', 'note']) k: TextEditingController(text: v(k)),
      'applicant_name': TextEditingController(text: p['applicant_name'] as String? ?? context.session.user?['name'] as String? ?? ''),
    };
    _city = p['city'] as String? ?? _city;
    if (p['lat'] != null) _point = LatLng(double.parse('${p['lat']}'), double.parse('${p['lng']}'));
    _expiry = DateTime.tryParse(v('license_expiry'));
    _ownVehicle = v('plate_no').isNotEmpty;
    _vehicleType = p['vehicle_type'] as String? ?? _vehicleType;
    _storeId = int.tryParse(v('store_id'));
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    final valid = _forms[_step].currentState!.validate();
    if (_store && _step == 1 && _point == null) {
      setState(() => _pointMissing = true);
      return;
    }
    if (!valid) return;
    _step < _steps - 1 ? _go(_step + 1) : _submit();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? v(String k) => _c[k]!.text.trim().isEmpty ? null : _c[k]!.text.trim();
    final session = context.session;
    try {
      await context.api.upload('/auth/application', fields: {
        'applicant_name': v('applicant_name'),
        'city': _city,
        'plan_id': _planId,
        'note': v('note'),
        if (_store) ...{
          for (final k in ['name_ar', 'name_en', 'address', 'commercial_reg_no']) k: v(k),
          'lat': _point!.latitude,
          'lng': _point!.longitude,
        } else ...{
          'license_no': v('license_no'),
          'license_expiry': DateFormat('yyyy-MM-dd', 'en').format(_expiry!),
          'store_id': _storeId,
          if (_ownVehicle) ...{
            'vehicle_type': _vehicleType,
            for (final k in ['vehicle_make', 'vehicle_model', 'plate_no']) k: v(k),
          },
        },
      }, files: {
        'documents[]': _docs,
      });
      await session.refresh(); // moves on to the status screen
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.display);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() async {
    final p = await MapPickerScreen.open(context, initial: _point ?? Geo.cityCenter(_city), locate: _point == null);
    if (p == null || !mounted) return;
    setState(() {
      _point = p;
      _pointMissing = false;
      _city = Geo.nearestCity(p) ?? _city;
    });
  }

  Future<void> _pickExpiry(FormFieldState<DateTime> field) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _expiry != null && _expiry!.isAfter(now) ? _expiry! : now.add(const Duration(days: 365)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: DateTime(now.year + 15),
    );
    if (d == null) return;
    setState(() => _expiry = d);
    field.didChange(d);
  }

  // ── fields
  Widget _text(String key, String label, {bool required = true, String? hint, bool ltr = false, int lines = 1, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: _c[key],
          minLines: lines,
          maxLines: lines,
          keyboardType: type,
          textDirection: ltr ? TextDirection.ltr : null,
          textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(labelText: context.t(label), hintText: hint == null ? null : context.t(hint), alignLabelWithHint: lines > 1),
          validator: !required
              ? null
              : (v) => (v ?? '').trim().isEmpty
                  ? context.t('app.required')
                  : const ['name_ar', 'applicant_name'].contains(key) && v!.trim().length < 3
                      ? context.t('app.short')
                      : null,
        ),
      );

  List<Widget> _stepOne() => _store
      ? [
          _text('name_ar', 'app.storeAr'),
          _text('name_en', 'app.storeEn', required: false, ltr: true),
          _text('applicant_name', 'app.yourName'),
          _text('commercial_reg_no', 'app.cr', required: false, ltr: true),
        ]
      : [
          _text('applicant_name', 'app.yourName'),
          _text('license_no', 'app.license', ltr: true),
          FormField<DateTime>(
            initialValue: _expiry,
            validator: (_) => _expiry == null ? context.t('app.licenseNeeded') : null,
            builder: (field) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: () => _pickExpiry(field),
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  isEmpty: _expiry == null,
                  decoration: InputDecoration(labelText: context.t('app.licenseExpiry'), errorText: field.errorText, suffixIcon: const Icon(Icons.event_outlined)),
                  child: _expiry == null ? null : Text(Fmt.date(_expiry!, context.lang)),
                ),
              ),
            ),
          ),
          CityField(value: _city, onChanged: (v) => setState(() => _city = v)),
        ];

  List<Widget> _stepTwo() => _store
      ? [
          if (_point == null)
            OutlinedButton.icon(
              onPressed: _pick,
              style: OutlinedButton.styleFrom(backgroundColor: RC.surface, minimumSize: const Size.fromHeight(120), side: BorderSide(color: _pointMissing ? RC.bad : RC.lineStrong)),
              icon: const Icon(Icons.add_location_alt_outlined, color: RC.accentInk, size: 28),
              label: Text(context.t('app.pickLocation')),
            )
          else ...[
            PlacePreview(_point!, kind: 'store', height: 190, onTap: _pick),
            Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: _pick, icon: const Icon(Icons.edit_location_alt_outlined, size: 18), label: Text(context.t('app.changeLocation')))),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(context.t(_pointMissing ? 'app.locationNeeded' : 'app.locationHint'), style: TextStyle(fontSize: 12.5, color: _pointMissing ? RC.bad : RC.text3)),
          ),
          const SizedBox(height: 8),
          CityField(value: _city, onChanged: (v) => setState(() => _city = v)),
          const SizedBox(height: 14),
          _text('address', 'app.address', hint: 'app.addressHint'),
        ]
      : [
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: SwitchListTile(
              value: _ownVehicle,
              onChanged: (v) => setState(() => _ownVehicle = v),
              title: Text(context.t('app.ownVehicle'), style: const TextStyle(fontWeight: FontWeight.w600)),
              activeTrackColor: RC.accent,
            ),
          ),
          const SizedBox(height: 14),
          if (_ownVehicle) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in ['motorcycle', 'car', 'pickup', 'van', 'truck'])
                ChoiceChip(
                  label: Text(context.t('vt.$t')),
                  selected: _vehicleType == t,
                  labelStyle: TextStyle(color: _vehicleType == t ? Colors.white : RC.text2, fontWeight: FontWeight.w500),
                  onSelected: (_) => setState(() => _vehicleType = t),
                ),
            ]),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _text('vehicle_make', 'app.make')),
              const SizedBox(width: 12),
              Expanded(child: _text('vehicle_model', 'app.model')),
            ]),
            _text('plate_no', 'app.plate', ltr: true),
          ],
          FutureBuilder(
            future: _stores,
            builder: (context, snap) => DropdownButtonFormField<int?>(
              initialValue: (snap.data ?? const []).any((s) => s['id'] == _storeId) ? _storeId : null,
              key: ValueKey(snap.hasData),
              isExpanded: true,
              decoration: InputDecoration(labelText: context.t('app.prefStore')),
              items: [
                DropdownMenuItem(value: null, child: Text(context.t('app.prefStoreNone'))),
                for (final s in snap.data ?? const <Map<String, dynamic>>[]) DropdownMenuItem(value: s['id'] as int, child: Text('${context.i18n.pick(s, 'name')} · ${cityName(context, '${s['city']}')}', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _storeId = v),
            ),
          ),
        ];

  List<Widget> _stepThree() => [
        Text(context.t('app.plan'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(context.t('app.planHint'), style: const TextStyle(fontSize: 12.5, color: RC.text3, height: 1.5)),
        const SizedBox(height: 12),
        FutureBuilder(
          future: _plans,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
            return Column(children: [
              for (final p in snap.data ?? const <Map<String, dynamic>>[])
                Padding(padding: const EdgeInsets.only(bottom: 10), child: PlanTile(plan: p, selected: _planId == p['id'], onTap: () => setState(() => _planId = _planId == p['id'] ? null : p['id'] as int))),
            ]);
          },
        ),
        const SizedBox(height: 12),
        Text(context.t(_store ? 'app.docsStore' : 'app.docsDriver'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(context.t('app.docsHint'), style: const TextStyle(fontSize: 12.5, color: RC.text3)),
        const SizedBox(height: 12),
        PhotoGrid(files: _docs, max: 5, onChanged: (f) => setState(() => _docs = f)),
        const SizedBox(height: 22),
        _text('note', 'app.note', required: false, lines: 3),
      ];

  @override
  Widget build(BuildContext context) {
    final kind = _store ? 'store' : 'driver';
    final titles = ['app.s1.$kind', 'app.s2.$kind', 'app.s3'];
    final pushed = widget.previous != null;
    return PopScope(
      canPop: _step == 0 && pushed,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _step > 0 ? BackButton(onPressed: () => _go(_step - 1)) : null,
          title: Text(context.t('app.form.$kind')),
          actions: [if (!pushed) IconButton(tooltip: context.t('common.logout'), icon: const Icon(Icons.logout_rounded, size: 20), onPressed: context.session.signOut)],
        ),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  for (var i = 0; i < _steps; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(child: AnimatedContainer(duration: const Duration(milliseconds: 250), height: 5, decoration: BoxDecoration(color: i <= _step ? RC.accent : RC.line, borderRadius: BorderRadius.circular(3)))),
                  ],
                ]),
                const SizedBox(height: 14),
                Text('${context.t('app.step')} ${_step + 1} ${context.t('app.of')} $_steps', style: const TextStyle(fontSize: 12.5, color: RC.text3)),
                const SizedBox(height: 2),
                Text(context.t(titles[_step]), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              ]),
            ),
            Expanded(
              child: Form(
                key: _forms[_step],
                child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(20, 6, 20, 20), children: switch (_step) { 0 => _stepOne(), 1 => _stepTwo(), _ => _stepThree() }),
              ),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: ErrorBox(_error!)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _busy ? null : _next, child: _busy ? const ButtonSpinner() : Text(context.t(_step == _steps - 1 ? 'app.submit' : 'common.next'))),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One subscription plan as a selectable row.
class PlanTile extends StatelessWidget {
  const PlanTile({super.key, required this.plan, required this.selected, this.onTap});
  final Map<String, dynamic> plan;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final price = plan['price'] as int? ?? 0;
    final parts = plan['max_parts'];
    final drivers = plan['max_drivers'];
    final limits = plan['audience'] != 'store'
        ? null
        : parts == null && drivers == null
            ? context.t('app.unlimited')
            : [if (parts != null) '$parts ${context.t('app.parts')}', if (drivers != null) '$drivers ${context.t('app.drivers')}'].join(' · ');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(RC.radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: selected ? RC.accentSoft : RC.surface, borderRadius: BorderRadius.circular(RC.radius), border: Border.all(color: selected ? RC.accent : RC.line, width: selected ? 2 : 1)),
        child: Row(children: [
          Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, color: selected ? RC.accent : RC.ink200),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.i18n.pick(plan, 'name'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(limits ?? context.i18n.pick(plan, 'description'), style: const TextStyle(fontSize: 12.5, color: RC.text2, height: 1.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(price == 0 ? context.t('app.free') : money(context, price), style: const TextStyle(fontWeight: FontWeight.w700, color: RC.accentInk)),
            Text('${plan['duration_days']} ${context.t('sub.days')}', style: const TextStyle(fontSize: 12, color: RC.text3)),
          ]),
        ]),
      ),
    );
  }
}
