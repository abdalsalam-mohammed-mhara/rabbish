import 'package:flutter/material.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'delivery.dart' show OptionRow;

/// The vehicle the store assigned to this driver + inspections + issue reports.
class VehicleScreen extends StatefulWidget {
  const VehicleScreen({super.key});
  @override
  State<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends State<VehicleScreen> {
  int _v = 0;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('drv.myVehicle'))),
      body: AsyncView<Map<String, dynamic>>(
        key: ValueKey(_v),
        live: true,
        loading: const SkeletonList(height: 120),
        load: () async {
          try {
            return (await context.api.get('/driver/vehicle')).map;
          } on ApiException catch (e) {
            if (e.status == 404) return const {}; // the store has not assigned one yet
            rethrow;
          }
        },
        builder: (context, j, reload) {
          if (j.isEmpty) return EmptyState(icon: Icons.local_shipping_outlined, title: context.t('drv.noVehicle'), subtitle: context.t('drv.noVehicleSub'));
          final v = FleetVehicle(j);
          final issues = ((j['issues'] as List?) ?? const []).cast<Map<String, dynamic>>();
          final inspections = ((j['inspections'] as List?) ?? const []).cast<Map<String, dynamic>>();
          return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
            Panel(
              color: RC.ink800,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.local_shipping_rounded, color: RC.accentBright, size: 34),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${v.make} ${v.model}', style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                    Text('${context.t('vt.${v.type}')} · ${v.year ?? ''} · ${v.color ?? ''}', style: const TextStyle(color: RC.ink300)),
                  ])),
                  PlateBadge(v.plate),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  StatusChip(v.status),
                  const Spacer(),
                  Text('${Fmt.number(v.odometer)} km', style: const TextStyle(color: RC.ink200, fontWeight: FontWeight.w600)),
                ]),
                if (v.registrationExpiry != null) ...[
                  const SizedBox(height: 8),
                  Text('${context.t('store.regExpires')} ${Fmt.date(v.registrationExpiry!, lang)}', style: const TextStyle(color: RC.ink300, fontSize: 12.5)),
                ],
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const InspectionScreen(phase: 'post_shift')));
                  setState(() => _v++);
                },
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(context.t('drv.inspection')),
              )),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: RC.bad),
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportIssueScreen()));
                  setState(() => _v++);
                },
                icon: const Icon(Icons.build_circle_outlined),
                label: Text(context.t('drv.reportIssue')),
              )),
            ]),
            if (issues.isNotEmpty) ...[
              SectionTitle.flush(context.t('store.issues')),
              for (final i in issues)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(child: Row(children: [
                    const Icon(Icons.warning_amber_rounded, color: RC.warn),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.t('drv.kind.${i['kind']}'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text('${i['description']}', style: const TextStyle(color: RC.text2)),
                    ])),
                    StatusChip(i['status'] == 'open' ? 'pending' : 'accepted', label: context.t('drv.issue.${i['status']}')),
                  ])),
                ),
            ],
            if (inspections.isNotEmpty) ...[
              SectionTitle.flush(context.t('drv.inspection')),
              for (final i in inspections)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(child: Row(children: [
                    const Icon(Icons.fact_check_rounded, color: RC.good),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${context.t(i['phase'] == 'pre_shift' ? 'drv.preShift' : 'drv.postShift')} · ${i['odometer_km'] ?? ''} km · ${i['fuel_level'] ?? ''}%')),
                    Text(Fmt.ago(DateTime.parse('${i['created_at']}'), lang), style: const TextStyle(color: RC.text3, fontSize: 12)),
                  ])),
                ),
            ],
          ]);
        },
      ),
    );
  }
}

/// Pre/post-shift vehicle check. Returns true when submitted.
class InspectionScreen extends StatefulWidget {
  const InspectionScreen({super.key, required this.phase});
  final String phase;
  @override
  State<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends State<InspectionScreen> {
  final _odo = TextEditingController();
  final _notes = TextEditingController();
  double _fuel = 50;
  List<UploadFile> _photos = [];
  bool _busy = false;
  final Map<String, String> _check = {for (final k in const ['tyres', 'lights', 'brakes', 'oil', 'body', 'cargo']) k: 'ok'};

  @override
  void dispose() {
    _odo.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final ok = await guarded(
      context,
      () => context.api.upload('/driver/vehicle/inspections', fields: {
        'phase': widget.phase, 'odometer_km': int.tryParse(_odo.text), 'fuel_level': _fuel.round(), 'checklist': _check, 'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      }, files: {
        if (_photos.isNotEmpty) 'photos[]': _photos,
      }),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${context.t('drv.inspection')} · ${context.t(widget.phase == 'pre_shift' ? 'drv.preShift' : 'drv.postShift')}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _odo, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('drv.odometer'), suffixText: 'km')),
          const SizedBox(height: 16),
          Row(children: [Text(context.t('drv.fuel'), style: const TextStyle(fontWeight: FontWeight.w600)), const Spacer(), Text('${_fuel.round()}%', style: const TextStyle(fontWeight: FontWeight.w700))]),
          Slider(value: _fuel, max: 100, divisions: 20, activeColor: _fuel < 25 ? RC.bad : RC.accent, onChanged: (v) => setState(() => _fuel = v)),
          const SizedBox(height: 8),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final k in _check.keys)
                ListTile(
                  title: Text(context.t('chk.$k')),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'ok', icon: Icon(Icons.check_rounded)),
                      ButtonSegment(value: 'issue', icon: Icon(Icons.priority_high_rounded)),
                    ],
                    selected: {_check[k]!},
                    onSelectionChanged: (s) => setState(() => _check[k] = s.first),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          Text(context.t('drv.photos'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          PhotoGrid(files: _photos, onChanged: (l) => setState(() => _photos = l)),
          const SizedBox(height: 16),
          TextField(controller: _notes, maxLines: 3, decoration: InputDecoration(labelText: context.t('common.notes'), alignLabelWithHint: true)),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy ? const ButtonSpinner() : Text(context.t(widget.phase == 'pre_shift' ? 'drv.startShift' : 'common.save')),
          ),
        ]),
      );
}

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});
  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  String _kind = 'mechanical';
  String _severity = 'medium';
  final _desc = TextEditingController();
  List<UploadFile> _photos = [];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _desc.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _error = _desc.text.trim().isEmpty ? context.t('app.required') : null);
    if (_error != null) return;
    setState(() => _busy = true);
    final ok = await guarded(
      context,
      () => context.api.upload('/driver/vehicle/issues', fields: {'kind': _kind, 'severity': _severity, 'description': _desc.text.trim()}, files: {if (_photos.isNotEmpty) 'photos[]': _photos}),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) {
      toast(context, context.t('drv.issueSent'));
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.t('drv.reportIssue'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in const ['mechanical', 'fuel', 'tyre', 'accident', 'electrical', 'other'])
              ChoiceChip(label: Text(context.t('drv.kind.$k')), selected: _kind == k, labelStyle: TextStyle(color: _kind == k ? Colors.white : RC.text2), onSelected: (_) => setState(() => _kind = k)),
          ]),
          const SizedBox(height: 18),
          Text(context.t('drv.severity'), style: const TextStyle(fontWeight: FontWeight.w600)),
          for (final s in const ['low', 'medium', 'high'])
            OptionRow(label: context.t('drv.sev.$s'), selected: _severity == s, onTap: () => setState(() => _severity = s)),
          const SizedBox(height: 8),
          TextField(controller: _desc, maxLines: 4, decoration: InputDecoration(labelText: context.t('drv.issueWhat'), errorText: _error, alignLabelWithHint: true)),
          const SizedBox(height: 16),
          Text(context.t('drv.photos'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          PhotoGrid(files: _photos, onChanged: (l) => setState(() => _photos = l)),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: RC.bad),
            onPressed: _busy ? null : _send,
            child: _busy ? const ButtonSpinner() : Text(context.t('support.send')),
          ),
        ]),
      );
}
