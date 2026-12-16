import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../customer_data.dart';
import 'home.dart';

/// Catalog search: free text / OEM, category, vehicle compatibility, condition, price, stock, sort.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => SearchScreenState();
}

class SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  int? _categoryId;
  int? _modelId;
  int? _year;
  Set<String> _conditions = {};
  int? _maxPrice; // LYD
  bool _inStock = true;
  String _sort = 'newest';
  List<Map<String, dynamic>> _cats = [];
  List<Part>? _results;
  int _total = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _run();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final r = await context.api.get('/catalog/categories');
      if (mounted) setState(() => _cats = r.list.where((c) => c['parent_id'] == null).toList());
    } on ApiException catch (_) {} // search itself reports connection problems
  }

  void _clear() {
    _q.clear();
    setState(() {
      _categoryId = _modelId = _year = _maxPrice = null;
      _conditions = {};
      _inStock = true;
    });
    _run();
  }

  /// Called from the home tab.
  void apply({int? categoryId, int? modelId, int? year}) {
    setState(() {
      _q.clear();
      _categoryId = categoryId;
      _modelId = modelId;
      _year = year;
    });
    _run();
  }

  Future<void> _run() async {
    setState(() => _loading = true);
    try {
      final res = await context.api.get('/catalog/parts', query: {
        'q': _q.text.trim(),
        'category_id': _categoryId,
        'model_id': _modelId,
        'year': _year,
        'condition': _conditions.isEmpty ? null : _conditions.toList(),
        'max_price': _maxPrice == null ? null : _maxPrice! * 1000,
        'in_stock': _inStock ? 1 : 0,
        'sort': _sort,
        'per_page': 40,
      });
      if (!mounted) return;
      setState(() {
        _results = res.list.map(Part.new).toList();
        _total = (res.meta['total'] as int?) ?? _results!.length;
      });
    } on ApiException catch (e) {
      if (mounted) toast(context, e.display);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onType(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _run);
  }

  Future<void> _openFilters() async {
    var conds = {..._conditions};
    var maxPrice = _maxPrice?.toDouble() ?? 20000;
    var inStock = _inStock;
    var sort = _sort;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, set) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.t('common.filters'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Text(context.t('filter.condition'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final c in const ['like_new', 'excellent', 'good', 'fair', 'needs_inspection'])
                FilterChip(
                  label: Text(context.t('cond.$c')),
                  selected: conds.contains(c),
                  labelStyle: TextStyle(color: conds.contains(c) ? Colors.white : RC.text2),
                  onSelected: (v) => set(() => v ? conds.add(c) : conds.remove(c)),
                ),
            ]),
            const SizedBox(height: 18),
            Row(children: [
              Text(context.t('filter.price'), style: const TextStyle(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text('≤ ${Fmt.money(maxPrice.round() * 1000, context.lang)}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
            Slider(value: maxPrice, min: 100, max: 20000, divisions: 199, activeColor: RC.accent, onChanged: (v) => set(() => maxPrice = v)),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: inStock, onChanged: (v) => set(() => inStock = v), title: Text(context.t('filter.inStock'))),
            Text(context.t('filter.sort'), style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final s in const ['newest', 'price_asc', 'price_desc'])
                ChoiceChip(label: Text(context.t('sort.$s')), selected: sort == s, labelStyle: TextStyle(color: sort == s ? Colors.white : RC.text2), onSelected: (_) => set(() => sort = s)),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => set(() {
                conds = {};
                maxPrice = 20000;
                inStock = true;
                sort = 'newest';
              }), child: Text(context.t('common.reset')))),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('common.apply')))),
            ]),
          ]),
        ),
      ),
    );
    if (applied == true) {
      setState(() {
        _conditions = conds;
        _maxPrice = maxPrice >= 20000 ? null : maxPrice.round();
        _inStock = inStock;
        _sort = sort;
      });
      _run();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final car = context.watch<CustomerData>().car;
    final activeFilters = _conditions.length + (_maxPrice != null ? 1 : 0) + (_inStock ? 0 : 1);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _q,
                  onChanged: _onType,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _run(),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: context.t('home.searchHint'),
                    suffixIcon: _q.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () {
                      _q.clear();
                      _run();
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: activeFilters > 0,
                label: Text('$activeFilters'),
                backgroundColor: RC.accent,
                child: IconButton.filled(onPressed: _openFilters, style: IconButton.styleFrom(backgroundColor: RC.ink800, minimumSize: const Size(54, 54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), tooltip: context.t('common.filters'), icon: const Icon(Icons.tune_rounded)),
              ),
            ]),
          ),
          SizedBox(
            height: 44,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              if (car != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    avatar: Icon(Icons.directions_car_rounded, size: 16, color: _modelId != null ? Colors.white : RC.text2),
                    label: Text(car.label(lang)),
                    labelStyle: TextStyle(color: _modelId != null ? Colors.white : RC.text2),
                    selected: _modelId != null,
                    onSelected: (v) {
                      setState(() {
                        _modelId = v ? car.model.id : null;
                        _year = v ? car.year : null;
                      });
                      _run();
                    },
                  ),
                ),
              for (final c in _cats)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(context.i18n.pick(c, 'name')),
                    selected: _categoryId == c['id'],
                    labelStyle: TextStyle(color: _categoryId == c['id'] ? Colors.white : RC.text2),
                    onSelected: (v) {
                      setState(() => _categoryId = v ? c['id'] as int : null);
                      _run();
                    },
                  ),
                ),
            ]),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2, color: RC.accent, backgroundColor: Colors.transparent) else const SizedBox(height: 2),
          Expanded(
            child: _results == null
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: GridView.builder(physics: const NeverScrollableScrollPhysics(), itemCount: 4, gridDelegate: partGrid(context), itemBuilder: (_, __) => const Skeleton(radius: RC.radius)),
                  )
                : _results!.isEmpty
                    ? EmptyState(icon: Icons.search_off_rounded, title: context.t('search.none'), subtitle: context.t('search.noneSub'), action: OutlinedButton(onPressed: _clear, child: Text(context.t('search.clear'))))
                    : CustomScrollView(slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                          sliver: SliverToBoxAdapter(child: Text('$_total ${context.t('search.results')}', style: const TextStyle(color: RC.text3))),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          sliver: SliverGrid.builder(
                            itemCount: _results!.length,
                            gridDelegate: partGrid(context),
                            itemBuilder: (context, i) => PartCard(part: _results![i], car: car),
                          ),
                        ),
                      ]),
          ),
        ]),
      ),
    );
  }
}
