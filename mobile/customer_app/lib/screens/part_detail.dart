import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../cart.dart';
import '../customer_data.dart';
import 'account.dart';
import 'home.dart';
import 'shell.dart';
import 'stores.dart';

class PartDetailScreen extends StatefulWidget {
  const PartDetailScreen({super.key, required this.partId});
  final int partId;
  @override
  State<PartDetailScreen> createState() => _PartDetailScreenState();
}

class _PartDetailScreenState extends State<PartDetailScreen> {
  int _img = 0;

  Future<(Part, List<Part>)> _load() async {
    final r = await context.api.get('/catalog/parts/${widget.partId}');
    return (Part(r.map), ((r.meta['similar'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Part.new).toList());
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final garage = context.watch<CustomerData>().cars;
    return Scaffold(
      body: AsyncView(
        load: _load,
        loading: ListView(physics: const NeverScrollableScrollPhysics(), padding: EdgeInsets.zero, children: const [
          Skeleton(height: 340, radius: 0),
          Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(height: 26), SizedBox(height: 12), Skeleton(width: 140, height: 30), SizedBox(height: 22), Skeleton(height: 150, radius: RC.radius)])),
        ]),
        builder: (context, data, _) {
          final (part, similar) = data;
          final fitsMine = garage.where((g) => part.compatibilities.any((c) => c.fits(g.model.id, g.year))).toList();
          final donor = part.donor;
          final store = part.store;

          return CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 300,
              backgroundColor: RC.surface,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(fit: StackFit.expand, children: [
                  PageView.builder(
                    itemCount: part.images.isEmpty ? 1 : part.images.length,
                    onPageChanged: (i) => setState(() => _img = i),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: part.images.isEmpty ? null : () => Navigator.push(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => _PhotoViewer(urls: part.images, start: i))),
                      child: part.images.isEmpty ? PartImage.of(part, radius: 0) : PartImage(part.images[i], radius: 0),
                    ),
                  ),
                  if (part.images.length > 1)
                    Positioned(
                      bottom: 12, left: 0, right: 0,
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (var i = 0; i < part.images.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _img ? 18 : 7, height: 7,
                            decoration: BoxDecoration(color: i == _img ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(4)),
                          ),
                      ]),
                    ),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [ConditionChip(part.condition), const SizedBox(width: 8), Text(part.categoryName(lang), style: const TextStyle(color: RC.text3))]),
                  const SizedBox(height: 10),
                  Text(part.title(lang), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3)),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(Fmt.money(part.price, lang), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    part.available > 0
                        ? StatusChip('available', label: '${context.t('part.available')} · ${part.available}')
                        : StatusChip('cancelled', label: context.t('part.unavailable')),
                  ]),
                  const SizedBox(height: 14),
                  _FitNotice(fits: fitsMine.firstOrNull, hasCars: garage.isNotEmpty),
                  const SizedBox(height: 18),
                  Panel(
                    child: Column(children: [
                      if (part.oem != null) KV(context.t('part.oem'), Align(alignment: AlignmentDirectional.centerStart, child: Mono(part.oem!, size: 14))),
                      KV(context.t('part.warranty'), Text('${part.warrantyDays} ${context.t('part.days')}')),
                      KV('SKU', Align(alignment: AlignmentDirectional.centerStart, child: Mono(part.sku))),
                    ]),
                  ),
                  if (part.description(lang) != null) ...[
                    SectionTitle.flush(context.t('part.description')),
                    Text(part.description(lang)!, style: const TextStyle(height: 1.6, color: RC.text2)),
                  ],
                  SectionTitle.flush(context.t('part.fits')),
                  Panel(
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (final c in part.compatibilities)
                        ListTile(
                          leading: const Icon(Icons.directions_car_outlined),
                          title: Text('${c.model.makeName(lang)} ${c.model.name(lang)}'),
                          subtitle: Text('${c.yearFrom} – ${c.yearTo}${c.engineCode != null ? ' · ${c.engineCode}' : ''}'),
                          trailing: garage.any((g) => c.fits(g.model.id, g.year)) ? const Icon(Icons.check_circle_rounded, color: RC.good) : null,
                        ),
                    ]),
                  ),
                  if (donor != null) ...[
                    SectionTitle.flush(context.t('part.donor')),
                    Panel(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(donor.label(lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        const SizedBox(height: 8),
                        if (donor.engineCode != null) KV(context.t('account.engine'), Align(alignment: AlignmentDirectional.centerStart, child: Mono(donor.engineCode!))),
                        if (donor.mileageKm != null) KV(context.t('part.mileage'), Text('${Fmt.number(donor.mileageKm!)} ${context.t('common.km')}')),
                        if (donor.chassisNo != null) KV(context.t('store.chassis'), Align(alignment: AlignmentDirectional.centerStart, child: Mono(donor.chassisNo!, size: 12))),
                        if (donor.origin != null) KV(context.t('part.origin'), Text(donor.origin!)),
                        if (donor.damageNotes != null) KV(context.t('part.damage'), Text(donor.damageNotes!)),
                      ]),
                    ),
                  ],
                  if (store != null) ...[
                    SectionTitle.flush(context.t('part.store')),
                    Panel(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoreScreen(store: store))),
                      child: Row(children: [
                        Container(width: 44, height: 44, decoration: BoxDecoration(color: RC.ink800, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.store_rounded, color: Colors.white)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(store.name(lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text([cityName(context, store.city), store.json['address']].where((x) => x != null && '$x'.isNotEmpty).join(' · '), style: const TextStyle(color: RC.text3, fontSize: 12.5), maxLines: 2),
                        ])),
                        const Icon(Icons.chevron_right_rounded, color: RC.ink200),
                      ]),
                    ),
                    if (store.lat != null) ...[
                      const SizedBox(height: 10),
                      PlacePreview(LatLng(store.lat!, store.lng!), kind: 'store'),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NewTicketScreen(kind: 'inquiry', partId: part.id, subject: part.title(lang)))),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: Text(context.t('part.ask')),
                    ),
                  ],
                  if (similar.isNotEmpty) ...[
                    SectionTitle.flush(context.t('part.similar')),
                    SizedBox(
                      height: 170 * .75 + 22 + MediaQuery.textScalerOf(context).scale(120),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: similar.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => SizedBox(width: 170, child: PartCard(part: similar[i], car: garage.firstOrNull)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 90),
                ]),
              ),
            ),
          ]);
        },
      ),
      bottomNavigationBar: _AddBar(partId: widget.partId),
    );
  }
}

/// The question every buyer of a used part asks first: does it fit my car?
class _FitNotice extends StatelessWidget {
  const _FitNotice({required this.fits, required this.hasCars});
  final GarageVehicle? fits;
  final bool hasCars;

  @override
  Widget build(BuildContext context) {
    final (color, bg, icon, text) = fits != null
        ? (RC.good, RC.goodSoft, Icons.verified_rounded, '${context.t('part.fitsYourCar')}: ${fits!.label(context.lang)}')
        : hasCars
            ? (RC.warn, RC.warnSoft, Icons.info_outline_rounded, context.t('part.notFit'))
            : (RC.info, RC.infoSoft, Icons.directions_car_outlined, context.t('part.noCar'));
    return Panel(
      color: bg,
      padding: const EdgeInsets.all(12),
      onTap: hasCars ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddVehicleScreen())),
      child: Row(children: [Icon(icon, color: color), const SizedBox(width: 10), Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)))]),
    );
  }
}

/// Full-screen photos with pinch zoom.
class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.urls, required this.start});
  final List<String> urls;
  final int start;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: PageView.builder(
          controller: PageController(initialPage: start),
          itemCount: urls.length,
          itemBuilder: (_, i) => InteractiveViewer(maxScale: 5, child: Center(child: PartImage(urls[i], radius: 0, aspect: 4 / 3))),
        ),
      );
}

class _AddBar extends StatelessWidget {
  const _AddBar({required this.partId});
  final int partId;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final inCart = cart.qtyOf(partId);
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(color: RC.surface, border: Border(top: BorderSide(color: RC.line))),
        child: Row(children: [
          if (inCart > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.popUntil(context, (r) => r.isFirst);
                  CustomerShell.tab.value = 2;
                },
                icon: const Icon(Icons.shopping_bag_rounded),
                label: Text('${context.t('part.inCart')} ($inCart)'),
              ),
            ),
          if (inCart > 0) const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: RC.accent),
              icon: const Icon(Icons.add_shopping_cart_rounded),
              label: Text(context.t('part.addToCart')),
              onPressed: () async {
                final res = await guarded(context, () => context.api.get('/catalog/parts/$partId'));
                if (res == null || !context.mounted) return;
                final ok = context.read<CartController>().add(Part(res.map));
                toast(context, context.t(ok ? 'part.added' : 'part.unavailable'));
              },
            ),
          ),
        ]),
      ),
    );
  }
}
