import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'shell.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _q = TextEditingController();
  bool _low = false;
  int _v = 0;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final canManage = context.watch<Session>().can('inventory.manage');
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: StoreHeader(
          title: context.t('store.inventory'),
          bottom: TabBar(indicatorColor: RC.accent, labelColor: RC.text1, unselectedLabelColor: RC.text3, tabs: [Tab(text: context.t('store.parts')), Tab(text: context.t('store.donors'))]),
        ),
        floatingActionButton: canManage
            ? FloatingActionButton.extended(
                backgroundColor: RC.accent,
                foregroundColor: Colors.white,
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const PartFormScreen()));
                  setState(() => _v++);
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(context.t('store.addPart')),
              )
            : null,
        body: TabBarView(children: [
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _q,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => setState(() => _v++),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: '${context.t('common.search')} — SKU / OEM'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                FilterChip(
                  avatar: Icon(Icons.warning_amber_rounded, size: 16, color: _low ? Colors.white : RC.warn),
                  label: Text(context.t('store.lowStock')),
                  selected: _low,
                  labelStyle: TextStyle(color: _low ? Colors.white : RC.text2),
                  onSelected: (v) => setState(() {
                    _low = v;
                    _v++;
                  }),
                ),
              ]),
            ),
            Expanded(
              child: AsyncView<List<Part>>(
                key: ValueKey(_v),
                loading: const SkeletonList(height: 86),
                load: () async => (await context.api.get('/store/parts', query: {'q': _q.text, 'low_stock': _low ? 1 : null, 'per_page': 100})).list.map(Part.new).toList(),
                builder: (context, parts, reload) => parts.isEmpty
                    ? EmptyState(icon: Icons.inventory_2_outlined, title: context.t(_q.text.isEmpty && !_low ? 'store.noParts' : 'search.none'), subtitle: _q.text.isEmpty && !_low ? context.t('store.noPartsSub') : null)
                    : RefreshIndicator(
                        onRefresh: reload,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: parts.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final p = parts[i];
                            return Panel(
                              padding: const EdgeInsets.all(10),
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => PartManageScreen(partId: p.id)));
                                await reload();
                              },
                              child: Row(children: [
                                PartImage.of(p, size: 64, radius: 8),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(p.title(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Row(children: [Mono(p.sku, size: 11.5, color: RC.text3), if (p.oem != null) ...[const Text('  ·  ', style: TextStyle(color: RC.text3)), Flexible(child: Mono(p.oem!, size: 11.5, color: RC.text3))]]),
                                  const SizedBox(height: 6),
                                  Row(children: [ConditionChip(p.condition), const Spacer(), Text(Fmt.money(p.price, lang), style: const TextStyle(fontWeight: FontWeight.w700))]),
                                ])),
                                const SizedBox(width: 10),
                                Column(children: [
                                  Text('${p.available}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.available == 0 ? RC.bad : (p.isLowStock ? RC.warn : RC.text1))),
                                  Text(context.t('store.avail'), style: const TextStyle(fontSize: 11, color: RC.text3)),
                                  if (p.reserved > 0) Text('+${p.reserved} ${context.t('store.reserved')}', style: const TextStyle(fontSize: 10.5, color: RC.info)),
                                ]),
                              ]),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ]),
          const _DonorList(),
        ]),
      ),
    );
  }
}

class _DonorList extends StatefulWidget {
  const _DonorList();
  @override
  State<_DonorList> createState() => _DonorListState();
}

class _DonorListState extends State<_DonorList> {
  int _v = 0;
  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return AsyncView<List<Map<String, dynamic>>>(
      key: ValueKey(_v),
      load: () async => (await context.api.get('/store/donor-vehicles')).list,
      builder: (context, list, reload) => ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
        if (context.watch<Session>().can('inventory.manage'))
          OutlinedButton.icon(
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const DonorFormScreen()));
              setState(() => _v++);
            },
            icon: const Icon(Icons.add_rounded),
            label: Text(context.t('store.addDonor')),
          ),
        const SizedBox(height: 12),
        for (final j in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Builder(builder: (context) {
                final d = DonorVehicle(j);
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.car_crash_outlined, color: RC.ink700),
                    const SizedBox(width: 10),
                    Expanded(child: Text(d.label(lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                    StatusChip('active', label: '${j['parts_count'] ?? 0} ${context.t('home.partsCount')}'),
                  ]),
                  const SizedBox(height: 8),
                  if (d.chassisNo != null) Mono(d.chassisNo!, size: 12, color: RC.text3),
                  const SizedBox(height: 4),
                  Text([if (d.engineCode != null) d.engineCode, if (d.mileageKm != null) '${Fmt.number(d.mileageKm!)} km', d.color, d.origin].whereType<String>().join(' · '), style: const TextStyle(color: RC.text2, fontSize: 12.5)),
                  if (d.damageNotes != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(d.damageNotes!, style: const TextStyle(color: RC.text3, fontSize: 12.5))),
                ]);
              }),
            ),
          ),
      ]),
    );
  }
}

/// Part detail for staff: stock ledger actions, archive, edit.
class PartManageScreen extends StatefulWidget {
  const PartManageScreen({super.key, required this.partId});
  final int partId;
  @override
  State<PartManageScreen> createState() => _PartManageScreenState();
}

class _PartManageScreenState extends State<PartManageScreen> {
  int _v = 0;

  Future<void> _adjust(Part p) async {
    var type = 'intake';
    final qty = TextEditingController(text: '1');
    final note = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ctx.t('store.adjustStock'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'intake', label: Text(ctx.t('store.intake')), icon: const Icon(Icons.add_box_outlined)),
                ButtonSegment(value: 'adjustment', label: Text(ctx.t('store.correct')), icon: const Icon(Icons.tune_rounded)),
                ButtonSegment(value: 'write_off', label: Text(ctx.t('store.writeOff')), icon: const Icon(Icons.delete_sweep_outlined)),
              ],
              selected: {type},
              onSelectionChanged: (s) => set(() => type = s.first),
            ),
            const SizedBox(height: 14),
            TextField(controller: qty, keyboardType: const TextInputType.numberWithOptions(signed: true), decoration: InputDecoration(labelText: ctx.t('common.qty'), helperText: type == 'adjustment' ? '±' : null)),
            const SizedBox(height: 12),
            TextField(controller: note, decoration: InputDecoration(labelText: ctx.t('common.notes'))),
            const SizedBox(height: 18),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.save'))),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final res = await guarded(context, () => context.api.post('/store/parts/${p.id}/stock', {'type': type, 'quantity': int.tryParse(qty.text) ?? 0, 'note': note.text}));
    if (res != null) setState(() => _v++);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final canManage = context.watch<Session>().can('inventory.manage');
    return Scaffold(
      appBar: AppBar(title: Text(context.t('common.details'))),
      body: AsyncView<Part>(
        key: ValueKey(_v),
        load: () async => Part((await context.api.get('/store/parts/${widget.partId}')).map),
        builder: (context, p, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          _PartPhotos(part: p, onChanged: canManage ? () => setState(() => _v++) : null),
          const SizedBox(height: 14),
          Row(children: [ConditionChip(p.condition), const SizedBox(width: 8), StatusChip(p.status == 'active' ? 'active' : 'cancelled', label: context.t('st.${p.status}'))]),
          const SizedBox(height: 8),
          Text(p.title(lang), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          Text(Fmt.money(p.price, lang), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: KpiTile(label: context.t('store.onHand'), value: '${p.onHand}')),
            const SizedBox(width: 10),
            Expanded(child: KpiTile(label: context.t('store.reserved'), value: '${p.reserved}')),
            const SizedBox(width: 10),
            Expanded(child: KpiTile(hero: true, label: context.t('store.sellable'), value: '${p.available}')),
          ]),
          const SizedBox(height: 14),
          Panel(child: Column(children: [
            KV('SKU', Align(alignment: AlignmentDirectional.centerStart, child: Mono(p.sku))),
            if (p.oem != null) KV('OEM', Align(alignment: AlignmentDirectional.centerStart, child: Mono(p.oem!))),
            KV(context.t('store.category'), Text(p.categoryName(lang))),
            if (p.donor != null) KV(context.t('store.donor'), Text(p.donor!.label(lang))),
            KV(context.t('store.compat'), Text(p.compatibilities.map((c) => '${c.model.name(lang)} ${c.yearFrom}–${c.yearTo}').join('\n'))),
          ])),
          if (canManage) ...[
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: () => _adjust(p), icon: const Icon(Icons.swap_vert_rounded), label: Text(context.t('store.adjustStock'))),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => PartFormScreen(existing: p)));
                setState(() => _v++);
              },
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.t('store.editPart')),
            ),
            if (p.status != 'archived') ...[
              const SizedBox(height: 10),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: RC.bad),
                onPressed: () async {
                  if (!await confirmDialog(context, title: context.t('store.archiveAsk'), body: context.t('store.archiveBody'), action: context.t('store.archive'), danger: true) || !context.mounted) return;
                  final r = await guarded(context, () => context.api.post('/store/parts/${p.id}/archive'));
                  if (r != null) setState(() => _v++);
                },
                icon: const Icon(Icons.archive_outlined),
                label: Text(context.t('store.archive')),
              ),
            ],
          ],
        ]),
      ),
    );
  }
}

/// Photos of a part with a button to add one straight from the camera.
class _PartPhotos extends StatefulWidget {
  const _PartPhotos({required this.part, this.onChanged});
  final Part part;
  final VoidCallback? onChanged;
  @override
  State<_PartPhotos> createState() => _PartPhotosState();
}

class _PartPhotosState extends State<_PartPhotos> {
  bool _busy = false;

  Future<void> _add() async {
    final files = await pickPhotos(context, max: 10 - widget.part.images.length);
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = true);
    final ok = await guarded(context, () => context.api.upload('/store/parts/${widget.part.id}/images', files: {'images[]': files}));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) widget.onChanged!();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.part.images;
    return Stack(children: [
      AspectRatio(
        aspectRatio: 16 / 10,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(RC.radius),
          child: PageView(children: [
            if (images.isEmpty) PartImage.of(widget.part, aspect: 16 / 10, radius: 0),
            for (final u in images) PartImage(u, aspect: 16 / 10, radius: 0),
          ]),
        ),
      ),
      if (images.length > 1)
        PositionedDirectional(
          bottom: 12,
          start: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xCC15171A), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [const Icon(Icons.photo_library_outlined, size: 14, color: Colors.white), const SizedBox(width: 5), Text('${images.length}', style: const TextStyle(color: Colors.white, fontSize: 12.5))]),
          ),
        ),
      if (widget.onChanged != null && images.length < 10)
        PositionedDirectional(
          bottom: 10,
          end: 10,
          child: FilledButton.icon(
            onPressed: _busy ? null : _add,
            style: FilledButton.styleFrom(backgroundColor: RC.ink800, minimumSize: const Size(48, 44), padding: const EdgeInsets.symmetric(horizontal: 14)),
            icon: _busy ? const ButtonSpinner() : const Icon(Icons.add_a_photo_outlined, size: 18),
            label: Text(context.t('store.addPhotos')),
          ),
        ),
    ]);
  }
}

/// Create / edit a part: names (AR/EN), OEM, category, condition, price, qty, donor car, compatibility, photos.
class PartFormScreen extends StatefulWidget {
  const PartFormScreen({super.key, this.existing});
  final Part? existing;
  @override
  State<PartFormScreen> createState() => _PartFormScreenState();
}

class _PartFormScreenState extends State<PartFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _titleAr = TextEditingController(text: widget.existing?.title('ar'));
  late final _titleEn = TextEditingController(text: widget.existing?.title('en'));
  late final _descAr = TextEditingController(text: widget.existing?.description('ar'));
  late final _oem = TextEditingController(text: widget.existing?.oem);
  late final _sku = TextEditingController(text: widget.existing?.sku ?? 'RB-${DateTime.now().millisecondsSinceEpoch % 100000}');
  late final _price = TextEditingController(text: widget.existing == null ? '' : '${widget.existing!.price ~/ 1000}');
  final _qty = TextEditingController(text: '1');
  late int? _category = widget.existing?.categoryId;
  late String _condition = widget.existing?.condition ?? 'good';
  late int? _donor = widget.existing?.donor?.id;
  late final List<Map<String, dynamic>> _compat = [
    for (final c in widget.existing?.compatibilities ?? <Compatibility>[]) {'vehicle_model_id': c.model.id, 'year_from': c.yearFrom, 'year_to': c.yearTo, 'label': c.model.name('ar')}
  ];
  List<UploadFile> _photos = [];
  late final List<({int id, String url})> _existing = [...?widget.existing?.imageRefs];
  final List<int> _removed = [];
  List<Map<String, dynamic>> _cats = [], _donors = [], _models = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists() async {
    final api = context.api;
    await guarded(context, () async {
      final r = await Future.wait([api.get('/catalog/categories'), api.get('/store/donor-vehicles'), api.get('/catalog/makes')]);
      final models = await Future.wait([for (final m in r[2].list) api.get('/catalog/makes/${m['id']}/models').then((ms) => [for (final x in ms.list) {...x, 'make': m}])]);
      if (!mounted) return;
      setState(() {
        _cats = r[0].list;
        _donors = r[1].list;
        _models = models.expand((l) => l).toList();
      });
    });
  }

  Future<void> _addCompat() async {
    int? model;
    final from = TextEditingController(text: '${DateTime.now().year - 6}');
    final to = TextEditingController(text: '${DateTime.now().year}');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(ctx.t('store.addCompat'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            decoration: InputDecoration(labelText: ctx.t('account.model')),
            items: [for (final m in _models) DropdownMenuItem(value: m['id'] as int, child: Text('${ctx.i18n.pick(m['make'] as Map<String, dynamic>, 'name')} ${ctx.i18n.pick(m, 'name')}'))],
            onChanged: (v) => model = v,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: from, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ctx.t('store.yearFrom')))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: to, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ctx.t('store.yearTo')))),
          ]),
          const SizedBox(height: 18),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.t('common.add'))),
        ]),
      ),
    );
    if (ok == true && model != null) {
      final m = _models.firstWhere((x) => x['id'] == model);
      setState(() => _compat.add({'vehicle_model_id': model, 'year_from': int.tryParse(from.text) ?? 2000, 'year_to': int.tryParse(to.text) ?? DateTime.now().year, 'label': context.i18n.pick(m, 'name')}));
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final body = {
      'title_ar': _titleAr.text, 'title_en': _titleEn.text, 'description_ar': _descAr.text, 'oem_number': _oem.text.isEmpty ? null : _oem.text,
      'sku': _sku.text, 'category_id': _category, 'condition': _condition, 'price': (int.tryParse(_price.text) ?? 0) * 1000,
      'donor_vehicle_id': _donor, if (widget.existing == null) 'quantity': int.tryParse(_qty.text) ?? 1,
      'compatibilities': [for (final c in _compat) {'vehicle_model_id': c['vehicle_model_id'], 'year_from': c['year_from'], 'year_to': c['year_to']}],
    };
    final res = await guarded(context, () => widget.existing == null ? context.api.post('/store/parts', body) : context.api.put('/store/parts/${widget.existing!.id}', body));
    if (!mounted) return;
    var saved = 'common.saved';
    if (res != null) {
      // The part is already stored at this point, so a photo problem must not look like a failed save.
      try {
        final id = res.map['id'];
        for (final image in _removed) {
          await context.api.delete('/store/parts/$id/images/$image');
        }
        if (_photos.isNotEmpty && mounted) await context.api.upload('/store/parts/$id/images', files: {'images[]': _photos});
      } on ApiException catch (_) {
        saved = 'photo.uploadFailed';
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (res != null) {
      toast(context, context.t(saved));
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i18n = context.i18n;
    String? req(String? v) => (v == null || v.trim().isEmpty) ? context.t('app.required') : null;
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? context.t('store.addPart') : context.t('store.editPart'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(context.t('store.photos'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          PhotoGrid(
            files: _photos,
            max: 10,
            addLabel: context.t('store.addPhotos'),
            existing: _existing,
            onRemoveExisting: (id) => setState(() {
              _removed.add(id);
              _existing.removeWhere((e) => e.id == id);
            }),
            onChanged: (l) => setState(() => _photos = l),
          ),
          const SizedBox(height: 8),
          Text(context.t('part.photosHint'), style: const TextStyle(fontSize: 12.5, color: RC.text3)),
          const SizedBox(height: 18),
          TextFormField(controller: _titleAr, validator: req, decoration: InputDecoration(labelText: context.t('store.titleAr'))),
          const SizedBox(height: 12),
          TextFormField(controller: _titleEn, validator: req, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: context.t('store.titleEn'))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _oem, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'OEM'))),
            const SizedBox(width: 10),
            Expanded(child: TextFormField(controller: _sku, validator: req, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: context.t('store.sku')))),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: ValueKey('cat-${_cats.length}'),
            initialValue: _cats.any((c) => c['id'] == _category) ? _category : null,
            isExpanded: true,
            validator: (v) => v == null ? context.t('app.required') : null,
            decoration: InputDecoration(labelText: context.t('store.category')),
            items: [for (final c in _cats) DropdownMenuItem(value: c['id'] as int, child: Text(i18n.pick(c, 'name')))],
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 14),
          Text(context.t('part.condition'), style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in const ['like_new', 'excellent', 'good', 'fair', 'needs_inspection'])
              ChoiceChip(label: Text(context.t('cond.$c')), selected: _condition == c, labelStyle: TextStyle(color: _condition == c ? Colors.white : RC.text2), onSelected: (_) => setState(() => _condition = c)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: TextFormField(controller: _price, validator: req, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('common.price'), suffixText: context.lang == 'ar' ? 'د.ل' : 'LYD'))),
            if (widget.existing == null) ...[const SizedBox(width: 10), Expanded(child: TextFormField(controller: _qty, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('common.qty'))))],
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            key: ValueKey('donor-${_donors.length}'),
            initialValue: _donors.any((d) => d['id'] == _donor) ? _donor : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.t('store.donor')),
            items: [
              DropdownMenuItem<int?>(value: null, child: Text(context.t('store.noDonor'))),
              for (final d in _donors) DropdownMenuItem<int?>(value: d['id'] as int, child: Text(DonorVehicle(d).label(context.lang))),
            ],
            onChanged: (v) => setState(() => _donor = v),
          ),
          const SizedBox(height: 14),
          TextFormField(controller: _descAr, maxLines: 3, decoration: InputDecoration(labelText: context.t('part.description'), alignLabelWithHint: true)),
          const SizedBox(height: 16),
          Row(children: [
            Text(context.t('store.compat'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            TextButton.icon(onPressed: _models.isEmpty ? null : _addCompat, icon: const Icon(Icons.add_rounded), label: Text(context.t('common.add'))),
          ]),
          for (var i = 0; i < _compat.length; i++)
            Card(
              child: ListTile(
                leading: const Icon(Icons.directions_car_outlined),
                title: Text('${_compat[i]['label']}'),
                subtitle: Text('${_compat[i]['year_from']} – ${_compat[i]['year_to']}'),
                trailing: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => _compat.removeAt(i))),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy ? null : _save, child: _busy ? const ButtonSpinner() : Text(context.t('common.save'))),
        ]),
      ),
    );
  }
}

/// Register a dismantled (donor) vehicle — make/model/year/engine/chassis.
class DonorFormScreen extends StatefulWidget {
  const DonorFormScreen({super.key});
  @override
  State<DonorFormScreen> createState() => _DonorFormScreenState();
}

class _DonorFormScreenState extends State<DonorFormScreen> {
  List<Map<String, dynamic>> _makes = [], _models = [];
  int? _make, _model, _year;
  final _chassis = TextEditingController();
  final _km = TextEditingController();
  final _color = TextEditingController();
  final _damage = TextEditingController();

  @override
  void initState() {
    super.initState();
    guarded(context, () async {
      final r = await context.api.get('/catalog/makes');
      if (mounted) setState(() => _makes = r.list);
    });
  }

  @override
  Widget build(BuildContext context) {
    final i18n = context.i18n;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('store.addDonor'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<int>(
          initialValue: _make,
          decoration: InputDecoration(labelText: context.t('account.make')),
          items: [for (final m in _makes) DropdownMenuItem(value: m['id'] as int, child: Text(i18n.pick(m, 'name')))],
          onChanged: (v) async {
            setState(() {
              _make = v;
              _model = null;
            });
            final r = await guarded(context, () => context.api.get('/catalog/makes/$v/models'));
            if (mounted && r != null) setState(() => _models = r.list);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          key: ValueKey('model-$_make-${_models.length}'),
          initialValue: _model,
          decoration: InputDecoration(labelText: context.t('account.model')),
          items: [for (final m in _models) DropdownMenuItem(value: m['id'] as int, child: Text(i18n.pick(m, 'name')))],
          onChanged: (v) => setState(() => _model = v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          initialValue: _year,
          decoration: InputDecoration(labelText: context.t('account.year')),
          items: [for (var y = DateTime.now().year; y >= 1995; y--) DropdownMenuItem(value: y, child: Text('$y'))],
          onChanged: (v) => setState(() => _year = v),
        ),
        const SizedBox(height: 12),
        TextField(controller: _chassis, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: context.t('store.chassis'))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(controller: _km, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.t('part.mileage'), suffixText: 'km'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _color, decoration: InputDecoration(labelText: context.t('store.color')))),
        ]),
        const SizedBox(height: 12),
        TextField(controller: _damage, maxLines: 3, decoration: InputDecoration(labelText: context.t('part.damage'), alignLabelWithHint: true)),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _model == null || _year == null
              ? null
              : () async {
                  final ok = await guarded(context, () => context.api.post('/store/donor-vehicles', {
                        'vehicle_model_id': _model, 'year': _year, 'chassis_no': _chassis.text, 'mileage_km': int.tryParse(_km.text), 'color': _color.text, 'damage_notes': _damage.text,
                      }));
                  if (ok != null && context.mounted) Navigator.pop(context, true);
                },
          child: Text(context.t('common.save')),
        ),
      ]),
    );
  }
}
