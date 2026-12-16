import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import '../cart.dart';
import '../customer_data.dart';
import 'addresses.dart';
import 'orders.dart';
import 'shell.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('cart.title'))),
      body: cart.lines.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: context.t('cart.empty'),
              subtitle: context.t('cart.emptySub'),
              action: FilledButton(onPressed: () => CustomerShell.tab.value = 1, child: Text(context.t('tab.search'))),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              if (cart.byStore.length > 1)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: RC.infoSoft, borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [const Icon(Icons.call_split_rounded, color: RC.info), const SizedBox(width: 10), Expanded(child: Text(context.t('cart.separate'), style: const TextStyle(color: RC.info)))]),
                ),
              for (final entry in cart.byStore.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
                  child: Row(children: [
                    const Icon(Icons.store_rounded, size: 18, color: RC.text3),
                    const SizedBox(width: 6),
                    Expanded(child: Text('${context.t('cart.fromStore')} ${entry.value.first.part.store?.name(lang) ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  ]),
                ),
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (final l in entry.value)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          PartImage.of(l.part, size: 64),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(l.part.title(lang), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(Fmt.money(l.part.price, lang), style: const TextStyle(fontWeight: FontWeight.w700)),
                            ]),
                          ),
                          _Stepper(qty: l.qty, max: l.part.available, onChanged: (q) => cart.setQty(l.part.id, q)),
                        ]),
                      ),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              Panel(child: Row(children: [
                Text(context.t('checkout.subtotal'), style: const TextStyle(color: RC.text2)),
                const Spacer(),
                Text(Fmt.money(cart.subtotal, lang), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              ])),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: RC.accent),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen())),
                child: Text(context.t('cart.checkout')),
              ),
            ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.qty, required this.max, required this.onChanged});
  final int qty;
  final int max;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(border: Border.all(color: RC.lineStrong), borderRadius: BorderRadius.circular(9)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(visualDensity: VisualDensity.compact, onPressed: () => onChanged(qty - 1), icon: Icon(qty == 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, size: 18)),
          Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: qty >= max ? null : () => onChanged(qty + 1), icon: const Icon(Icons.add_rounded, size: 18)),
        ]),
      );
}

/// Address → per-store quote (delivery fee by distance) → payment → place.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  Map<String, dynamic>? _quote;
  static const _payment = 'cash_on_delivery';
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _requote();
  }

  int? get _addressId => context.read<CustomerData>().address?.id;

  Future<void> _requote() async {
    if (_addressId == null) return;
    final cart = context.read<CartController>();
    final res = await guarded(context, () => context.api.post('/customer/cart/quote', {'items': cart.toPayload(), 'address_id': _addressId}));
    if (res != null && mounted) setState(() => _quote = res.map);
  }

  Future<void> _changeAddress() async {
    if (await chooseAddress(context) && mounted) {
      setState(() => _quote = null);
      await _requote();
    }
  }

  Future<void> _place() async {
    setState(() => _busy = true);
    final cart = context.read<CartController>();
    final res = await guarded(context, () => context.api.post('/customer/checkout', {'items': cart.toPayload(), 'address_id': _addressId, 'payment_method': _payment, 'note': _note.text.trim().isEmpty ? null : _note.text.trim()}));
    if (!mounted) return;
    setState(() => _busy = false);
    if (res == null) return;
    cart.clear();
    final orders = ((res.map['orders'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Order.new).toList();
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 72, height: 72, decoration: const BoxDecoration(color: RC.goodSoft, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: RC.good, size: 40)),
          const SizedBox(height: 16),
          Text(ctx.t('checkout.success'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(ctx.t('checkout.successSub'), textAlign: TextAlign.center, style: const TextStyle(color: RC.text3)),
          const SizedBox(height: 14),
          for (final o in orders) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Mono(o.number), const Spacer(), Text(o.store.name(ctx.lang), style: const TextStyle(color: RC.text2))])),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('tab.orders')))),
        ]),
      ),
    );
    if (!mounted) return;
    Navigator.popUntil(context, (r) => r.isFirst);
    CustomerShell.tab.value = 3;
    OrdersScreen.refresh.value++;
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final groups = ((_quote?['groups'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final address = context.watch<CustomerData>().address;
    final allOk = groups.every((g) => (g['lines'] as List).every((l) => l['ok'] == true));
    return Scaffold(
      appBar: AppBar(title: Text(context.t('checkout.title'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        SectionTitle.flush(context.t('checkout.address'), action: address == null ? null : context.t('home.change'), onAction: _changeAddress),
        Panel(
          onTap: _changeAddress,
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: RC.accentSoft, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.place_outlined, color: RC.accentInk)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(address?.label ?? context.t('home.addAddress'), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(address?.line ?? context.t('checkout.noAddress'), style: const TextStyle(color: RC.text2, fontSize: 13, height: 1.5)),
              ]),
            ),
          ]),
        ),
        if (address?.lat != null) Padding(padding: const EdgeInsets.only(top: 10), child: PlacePreview(LatLng(address!.lat!, address.lng!), height: 120)),
        SectionTitle.flush(context.t('orders.items')),
        if (_quote == null && address != null) const Skeleton(height: 150, radius: RC.radius),
        if (address == null) Text(context.t('checkout.noAddress'), style: const TextStyle(color: RC.text3)),
        for (final g in groups) ...[
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.store_rounded, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(context.i18n.pick(g['store'] as Map<String, dynamic>, 'name'), style: const TextStyle(fontWeight: FontWeight.w700))),
              ]),
              const Divider(height: 20),
              for (final l in (g['lines'] as List).cast<Map<String, dynamic>>())
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(child: Text('${context.i18n.pick(l, 'title')} × ${l['quantity']}', style: TextStyle(color: l['ok'] == true ? RC.text1 : RC.bad))),
                    Text(Fmt.money(l['line_total'] as int, lang)),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text('${context.t('checkout.delivery')} · ${g['distance_km']} ${context.t('common.km')}', style: const TextStyle(color: RC.text3))),
                  Text(Fmt.money(g['delivery_fee'] as int, lang), style: const TextStyle(color: RC.text3)),
                ]),
              ),
              const Divider(height: 20),
              Row(children: [Text(context.t('common.total'), style: const TextStyle(fontWeight: FontWeight.w600)), const Spacer(), Text(Fmt.money(g['total'] as int, lang), style: const TextStyle(fontWeight: FontWeight.w700))]),
            ]),
          ),
          const SizedBox(height: 10),
        ],
        SectionTitle.flush(context.t('checkout.payment')),
        Panel(
          padding: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.payments_outlined, color: RC.accentInk),
            title: Text(context.t('checkout.cod'), style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.check_circle_rounded, color: RC.good),
          ),
        ),
        const SizedBox(height: 12),
        TextField(controller: _note, maxLines: 2, decoration: InputDecoration(labelText: context.t('checkout.note'))),
        const SizedBox(height: 18),
        if (_quote != null)
          Panel(
            color: RC.ink800,
            child: Row(children: [
              Text(context.t('common.total'), style: const TextStyle(color: RC.ink300)),
              const Spacer(),
              Text(Fmt.money(_quote!['grand_total'] as int, lang), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
            ]),
          ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: RC.accent),
          onPressed: _busy || _quote == null || !allOk || _addressId == null ? null : _place,
          child: _busy ? const ButtonSpinner() : Text(context.t('checkout.place')),
        ),
      ]),
    );
  }
}
