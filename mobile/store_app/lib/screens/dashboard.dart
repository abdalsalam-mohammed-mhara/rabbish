import 'package:flutter/material.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'inventory.dart';
import 'shell.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: StoreHeader(title: context.t('store.dashboard')),
      body: AsyncView<Map<String, dynamic>>(
        live: true,
        loading: const SkeletonList(height: 108),
        load: () async => (await context.api.get('/store/dashboard')).map,
        builder: (context, d, reload) {
          final today = d['today'] as Map<String, dynamic>;
          final orders = d['orders'] as Map<String, dynamic>;
          final inv = d['inventory'] as Map<String, dynamic>;
          final fleet = d['fleet'] as Map<String, dynamic>?;
          final del = d['deliveries'] as Map<String, dynamic>?;
          final rev = ((d['revenue_7d'] as List?) ?? const []).cast<Map<String, dynamic>>();
          final low = ((inv['low_stock'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Part.new).toList();

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              if (context.api.isMock) const Padding(padding: EdgeInsets.only(bottom: 12), child: DemoBanner()),
              const SubscriptionAlert(margin: EdgeInsets.only(bottom: 12)),
              Row(children: [
                Expanded(child: KpiTile(hero: true, icon: Icons.payments_outlined, label: context.t('store.todaySales'), value: Fmt.money(today['sales'] as int, lang))),
                const SizedBox(width: 12),
                Expanded(child: KpiTile(icon: Icons.receipt_outlined, label: context.t('store.todayOrders'), value: '${today['orders']}')),
              ]),
              const SizedBox(height: 12),
              Panel(
                child: Row(children: [
                  _stat(context, context.t('store.pending'), orders['pending'], RC.warn),
                  _divider(),
                  _stat(context, context.t('store.inProgress'), orders['in_progress'], RC.info),
                  _divider(),
                  _stat(context, context.t('store.completed'), orders['completed'], RC.good),
                ]),
              ),
              if (rev.isNotEmpty) ...[
                SectionTitle.flush(context.t('store.revenue7d')),
                Panel(child: SizedBox(height: 150, child: _Bars(values: rev.map((r) => (r['revenue'] as int)).toList(), labels: rev.map((r) => '${r['day']}'.substring(8)).toList(), lang: lang))),
              ],
              if (del != null) ...[
                SectionTitle.flush(context.t('store.deliveries')),
                Row(children: [
                  Expanded(child: KpiTile(label: context.t('store.activeDeliveries'), value: '${del['active']}')),
                  const SizedBox(width: 12),
                  Expanded(child: KpiTile(label: context.t('drv.delivered'), value: '${del['delivered_today']}')),
                  const SizedBox(width: 12),
                  Expanded(child: KpiTile(label: context.t('store.avgDelivery'), value: '${del['avg_minutes']} ${context.t('common.min')}')),
                ]),
              ],
              if (fleet != null) ...[
                SectionTitle.flush(context.t('store.fleetStatus')),
                Panel(
                  child: Column(children: [
                    _fleetRow(context, context.t('store.vehicles'), (fleet['vehicles'] as Map).cast<String, dynamic>()),
                    const Divider(height: 22),
                    _fleetRow(context, context.t('store.drivers'), (fleet['drivers'] as Map).cast<String, dynamic>()),
                  ]),
                ),
              ],
              SectionTitle.flush('${context.t('store.lowStock')} · ${low.length}'),
              if (low.isEmpty)
                Panel(child: Text(context.t('store.stockOk'), style: const TextStyle(color: RC.text3)))
              else
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (final p in low)
                      ListTile(
                        leading: PartImage.of(p, size: 44, radius: 8),
                        title: Text(p.title(lang), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${context.t('store.onHand')}: ${p.onHand} · ${context.t('store.reserved')}: ${p.reserved}'),
                        trailing: StatusChip(p.available == 0 ? 'cancelled' : 'pending', label: '${p.available}'),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartManageScreen(partId: p.id))),
                      ),
                  ]),
                ),
            ]),
          );
        },
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: RC.line);

  Widget _stat(BuildContext context, String label, dynamic v, Color c) => Expanded(
        child: Column(children: [
          Text('$v', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: RC.text3), textAlign: TextAlign.center),
        ]),
      );

  Widget _fleetRow(BuildContext context, String title, Map<String, dynamic> counts) => Row(children: [
        SizedBox(width: 90, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
        Expanded(
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in counts.entries)
              if ((e.value as int) > 0) StatusChip(e.key, label: '${context.t('st.${e.key}')} ${e.value}'),
          ]),
        ),
      ]);
}

/// Minimal single-series bar chart (values in dirhams), mirrored automatically in RTL.
class _Bars extends StatelessWidget {
  const _Bars({required this.values, required this.labels, required this.lang});
  final List<int> values;
  final List<String> labels;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final max = values.fold<int>(1, (a, v) => v > a ? v : a);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var i = 0; i < values.length; i++)
        Expanded(
          child: Tooltip(
            message: '${labels[i]} · ${Fmt.money(values[i], lang)}',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(Fmt.money(values[i], lang).split(' ').first, style: const TextStyle(fontSize: 9.5, color: RC.text3)),
                const SizedBox(height: 4),
                Container(
                  height: 100 * values[i] / max + 2,
                  decoration: BoxDecoration(color: i == values.length - 1 ? RC.accent : RC.ink600, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                ),
                const SizedBox(height: 6),
                Text(labels[i], style: const TextStyle(fontSize: 11, color: RC.text3)),
              ]),
            ),
          ),
        ),
    ]);
  }
}
