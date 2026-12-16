import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../customer_data.dart';
import 'home.dart';

/// All stores on a map, with the same stores as swipeable cards underneath.
class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});
  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  final _cards = PageController(viewportFraction: .84);
  int _selected = 0;

  @override
  void dispose() {
    _cards.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final address = context.watch<CustomerData>().address;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('stores.title'))),
      body: AsyncView<List<Map<String, dynamic>>>(
        load: () async => (await context.api.get('/catalog/stores', query: {'lat': address?.lat, 'lng': address?.lng, 'per_page': 100})).list,
        builder: (context, all, _) {
          final stores = all.where((s) => s['lat'] != null).toList();
          if (stores.isEmpty) return EmptyState(icon: Icons.store_outlined, title: context.t('stores.none'));
          final s = StoreRef(stores[_selected.clamp(0, stores.length - 1)]);
          return Stack(children: [
            _StoresMap(
              stores: stores,
              focus: LatLng(s.lat!, s.lng!),
              home: address?.lat == null ? null : LatLng(address!.lat!, address.lng!),
              onTap: (i) => _cards.animateToPage(i, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic),
            ),
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              height: 118,
              child: PageView.builder(
                controller: _cards,
                itemCount: stores.length,
                onPageChanged: (i) => setState(() => _selected = i),
                itemBuilder: (_, i) => Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: StoreCard(store: stores[i])),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _StoresMap extends StatefulWidget {
  const _StoresMap({required this.stores, required this.focus, required this.home, required this.onTap});
  final List<Map<String, dynamic>> stores;
  final LatLng focus;
  final LatLng? home;
  final ValueChanged<int> onTap;
  @override
  State<_StoresMap> createState() => _StoresMapState();
}

class _StoresMapState extends State<_StoresMap> {
  final _map = MapController();

  @override
  void didUpdateWidget(_StoresMap old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) _map.move(widget.focus, 13.5);
  }

  @override
  Widget build(BuildContext context) => RabbishMap(
        controller: _map,
        center: widget.focus,
        zoom: 12.5,
        pins: [
          if (widget.home != null) MapPin(point: widget.home!, kind: 'destination'),
          for (final (i, s) in widget.stores.indexed)
            MapPin(point: LatLng(StoreRef(s).lat!, StoreRef(s).lng!), kind: 'store', label: StoreRef(s).name(context.lang), onTap: () => widget.onTap(i)),
        ],
      );
}

/// One store: where it is, how to reach it, and everything it sells.
class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key, required this.store});
  final StoreRef store;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final car = context.watch<CustomerData>().car;
    return Scaffold(
      appBar: AppBar(title: Text(store.name(lang), overflow: TextOverflow.ellipsis)),
      body: AsyncView<(StoreRef, List<Part>)>(
        load: () async {
          final r = await Future.wait([context.api.get('/catalog/stores/${store.id}'), context.api.get('/catalog/parts', query: {'store_id': store.id, 'per_page': 60})]);
          return (StoreRef(r[0].map), r[1].list.map(Part.new).toList());
        },
        builder: (context, data, _) {
          final (s, parts) = data;
          final point = s.lat == null ? null : LatLng(s.lat!, s.lng!);
          return CustomScrollView(slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverList.list(children: [
                if (point != null) RabbishMap(height: 170, zoom: 14.5, pins: [MapPin(point: point, kind: 'store')]),
                const SizedBox(height: 14),
                Text(s.name(lang), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text([cityName(context, s.city), s.json['address']].where((x) => x != null && '$x'.isNotEmpty).join(' · '), style: const TextStyle(color: RC.text2, height: 1.5)),
                const SizedBox(height: 14),
                Row(children: [
                  if (s.phone != null) Expanded(child: OutlinedButton.icon(onPressed: () => callPhone(s.phone), icon: const Icon(Icons.call_outlined, size: 19), label: Text(context.t('common.call')))),
                  if (s.phone != null && point != null) const SizedBox(width: 10),
                  if (point != null) Expanded(child: OutlinedButton.icon(onPressed: () => openNavigation(point), icon: const Icon(Icons.directions_outlined, size: 19), label: Text(context.t('drv.navigate')))),
                ]),
              ]),
            ),
            SliverToBoxAdapter(child: SectionTitle('${context.t('stores.parts')} (${parts.length})')),
            if (parts.isEmpty)
              SliverToBoxAdapter(child: EmptyState(icon: Icons.inventory_2_outlined, title: context.t('home.emptyParts')))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid.builder(itemCount: parts.length, gridDelegate: partGrid(context), itemBuilder: (_, i) => PartCard(part: parts[i], car: car)),
              ),
          ]);
        },
      ),
    );
  }
}
