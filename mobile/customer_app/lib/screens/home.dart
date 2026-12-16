import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../customer_data.dart';
import 'account.dart';
import 'addresses.dart';
import 'orders.dart';
import 'part_detail.dart';
import 'shell.dart';
import 'stores.dart';

typedef SearchCallback = void Function({int? categoryId, int? modelId, int? year});

typedef _HomeData = ({List<Map<String, dynamic>> categories, List<Map<String, dynamic>> stores, List<Part> latest, Order? active});

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSearch});
  final SearchCallback onSearch;

  Future<_HomeData> _load(BuildContext context) async {
    final api = context.api;
    final data = context.read<CustomerData>();
    await data.load();
    final a = data.address;
    final r = await Future.wait([
      api.get('/catalog/categories'),
      api.get('/catalog/stores', query: {'lat': a?.lat, 'lng': a?.lng, 'per_page': 8}),
      api.get('/catalog/parts', query: {'per_page': 8, 'sort': 'newest'}),
      api.get('/customer/orders', query: {'scope': 'active', 'per_page': 10}),
    ]);
    final orders = r[3].list.map(Order.new).toList();
    return (
      categories: r[0].list.where((c) => c['parent_id'] == null).toList(),
      stores: r[1].list,
      latest: r[2].list.map(Part.new).toList(),
      active: orders.where((o) => o.status == 'out_for_delivery').firstOrNull ?? orders.firstOrNull,
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          body: AsyncView<_HomeData>(
            live: true,
            load: () => _load(context),
            loading: _page(context, null, () async {}),
            builder: (context, data, reload) => RefreshIndicator(onRefresh: reload, child: _page(context, data, reload)),
          ),
        ),
      );

  Widget _page(BuildContext context, _HomeData? data, Future<void> Function() reload) {
    final car = context.watch<CustomerData>().car;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      _Header(onSearch: onSearch, reload: reload),
      if (data?.active case final order?) Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: _ActiveOrder(order: order, reload: reload)),
      SectionTitle(context.t('home.categories')),
      _Categories(categories: data?.categories, onTap: (id) => onSearch(categoryId: id)),
      if (data == null || data.stores.isNotEmpty) ...[
        SectionTitle(context.t('home.stores'), action: context.t('stores.map'), onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoresScreen()))),
        SizedBox(
          height: 118,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: data?.stores.length ?? 3,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => SizedBox(width: 250, child: data == null ? const Skeleton(height: 118, radius: RC.radius) : StoreCard(store: data.stores[i])),
          ),
        ),
      ],
      SectionTitle(context.t('home.latest'), action: context.t('common.seeAll'), onAction: () => onSearch()),
      if (data != null && data.latest.isEmpty) EmptyState(icon: Icons.inventory_2_outlined, title: context.t('home.emptyParts')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: GridView.builder(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data?.latest.length ?? 4,
          gridDelegate: partGrid(context),
          itemBuilder: (context, i) => data == null ? const Skeleton(radius: RC.radius) : PartCard(part: data.latest[i], car: car),
        ),
      ),
    ]);
  }
}

/// Dark header: where to deliver, search, and the customer's car.
class _Header extends StatelessWidget {
  const _Header({required this.onSearch, required this.reload});
  final SearchCallback onSearch;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CustomerData>();
    final address = data.address;
    final car = data.car;
    return Container(
      decoration: const BoxDecoration(color: RC.ink800, borderRadius: BorderRadius.vertical(bottom: Radius.circular(26))),
      clipBehavior: Clip.antiAlias,
      child: GearBackdrop(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const BrandMark(size: 42, background: RC.ink700),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      if (await chooseAddress(context)) await reload();
                    },
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.t('home.deliverTo'), style: const TextStyle(color: RC.ink300, fontSize: 12)),
                      Row(children: [
                        Flexible(
                          child: Text(address == null ? context.t('home.addAddress') : '${address.label} · ${address.district ?? cityName(context, address.city)}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w600)),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: RC.accentBright, size: 22),
                      ]),
                    ]),
                  ),
                ),
                NotificationBell(color: Colors.white, onOpen: (d) => openNotification(context, d)),
              ]),
              const SizedBox(height: 14),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSearch(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(children: [
                      const Icon(Icons.search_rounded, color: RC.accent),
                      const SizedBox(width: 10),
                      Expanded(child: Text(context.t('home.searchHint'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RC.text3))),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: RC.ink700,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: car == null
                      ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVehicleScreen()))
                      : () => onSearch(modelId: car.model.id, year: car.year),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      const Icon(Icons.directions_car_rounded, color: RC.accentBright, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(car?.label(context.lang) ?? context.t('account.addVehicle'), style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700)),
                          Text(context.t(car == null ? 'home.addCarSub' : 'home.fitsYour'), style: const TextStyle(color: RC.ink300, fontSize: 12.5)),
                        ]),
                      ),
                      if (car != null)
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GarageScreen())),
                          style: TextButton.styleFrom(foregroundColor: RC.accentBright, minimumSize: const Size(48, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
                          child: Text(context.t('home.change')),
                        )
                      else
                        const Icon(Icons.add_circle_outline_rounded, color: RC.ink300),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The order in progress with a five-step bar; jumps to live tracking once the driver is on the way.
class _ActiveOrder extends StatelessWidget {
  const _ActiveOrder({required this.order, required this.reload});
  final Order order;
  final Future<void> Function() reload;

  static const _flow = ['pending', 'accepted', 'preparing', 'ready_for_delivery', 'out_for_delivery'];

  @override
  Widget build(BuildContext context) {
    final step = _flow.indexOf(order.status);
    final tracking = const ['picked_up', 'on_the_way'].contains(order.delivery?.status);
    return Panel(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => tracking ? TrackingScreen(orderId: order.id) : OrderDetailScreen(orderId: order.id)));
        await reload();
      },
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.t('home.activeOrder'), style: const TextStyle(color: RC.text3, fontSize: 12.5)),
              Text(context.t('st.${order.status}'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
            ]),
          ),
          if (tracking)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: RC.accent, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.near_me_rounded, color: Colors.white, size: 17),
                const SizedBox(width: 6),
                Text(context.t('orders.track'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            )
          else
            Mono(order.number, size: 12, color: RC.text3),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          for (var i = 0; i < _flow.length; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(child: Container(height: 5, decoration: BoxDecoration(color: i <= step ? RC.accent : RC.line, borderRadius: BorderRadius.circular(3)))),
          ],
        ]),
        const SizedBox(height: 10),
        Text(order.items.map((i) => i.title(context.lang)).join('، '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RC.text2, fontSize: 13)),
      ]),
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.categories, required this.onTap});
  final List<Map<String, dynamic>>? categories;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: GridView.builder(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories?.length ?? 10,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 6, mainAxisExtent: 66 + MediaQuery.textScalerOf(context).scale(34)),
          itemBuilder: (context, i) {
            final c = categories?[i];
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: c == null ? null : () => onTap(c['id'] as int),
              child: Column(children: [
                const SizedBox(height: 4),
                if (c == null)
                  const Skeleton(width: 54, height: 54, radius: 16)
                else
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(color: RC.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: RC.line)),
                    child: Icon(categoryIcon(c['icon'] as String?), color: RC.ink700),
                  ),
                const SizedBox(height: 6),
                if (c != null)
                  Text(context.i18n.pick(c, 'name'), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, height: 1.25, color: RC.text2, fontWeight: FontWeight.w500)),
              ]),
            );
          },
        ),
      );
}

class StoreCard extends StatelessWidget {
  const StoreCard({super.key, required this.store});
  final Map<String, dynamic> store;

  @override
  Widget build(BuildContext context) {
    final s = StoreRef(store);
    final from = context.watch<CustomerData>().address;
    final km = from?.lat == null || s.lat == null ? null : Geo.km(LatLng(from!.lat!, from.lng!), LatLng(s.lat!, s.lng!));
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreScreen(store: s))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: RC.ink800, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.store_rounded, color: RC.accentBright, size: 21)),
          const SizedBox(width: 10),
          Expanded(child: Text(s.name(context.lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35))),
        ]),
        const Spacer(),
        Row(children: [
          const Icon(Icons.place_outlined, size: 15, color: RC.text3),
          const SizedBox(width: 3),
          Expanded(child: Text([cityName(context, s.city), if (km != null) '${km < 10 ? km.toStringAsFixed(1) : km.round()} ${context.t('common.km')}'].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: RC.text3, fontSize: 12.5))),
          if (store['parts_count'] != null) Text('${store['parts_count']} ${context.t('home.partsCount')}', style: const TextStyle(color: RC.accentInk, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      ]),
    );
  }
}

/// Two columns; the height follows the image ratio and the phone's text size so nothing is ever cut off.
SliverGridDelegate partGrid(BuildContext context) {
  final width = (MediaQuery.sizeOf(context).width - 44) / 2;
  return SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: width * .75 + 22 + MediaQuery.textScalerOf(context).scale(120));
}

/// Grid card used on home, in stores and in search results.
class PartCard extends StatelessWidget {
  const PartCard({super.key, required this.part, this.car});
  final Part part;
  final GarageVehicle? car;

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final fits = car != null && part.compatibilities.any((c) => c.fits(car!.model.id, car!.year));
    return Panel(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartDetailScreen(partId: part.id))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Stack(children: [
          PartImage.of(part, aspect: 4 / 3, radius: 0),
          PositionedDirectional(top: 8, start: 8, child: ConditionChip(part.condition)),
          if (fits)
            PositionedDirectional(
              bottom: 8,
              start: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: RC.good, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                  const SizedBox(width: 3),
                  Text(context.t('part.fitsYourCar'), style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
        ]),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(part.title(lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.35)),
              if (part.donor != null) Text(part.donor!.label(lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: RC.text3)),
              const Spacer(),
              Text(money(context, part.price), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              Text(part.store?.name(lang) ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: RC.text3)),
            ]),
          ),
        ),
      ]),
    );
  }
}
