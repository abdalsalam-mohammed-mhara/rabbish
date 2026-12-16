import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';
import 'brand.dart';
import 'format.dart';
import 'i18n.dart';
import 'models.dart';
import 'push.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens the dialler with the number; the person presses call.
Future<void> callPhone(String? phone) async {
  if (phone != null && phone.isNotEmpty) await launchUrl(Uri(scheme: 'tel', path: phone));
}

Future<bool> confirmDialog(BuildContext context, {required String title, String? body, required String action, bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: body == null ? null : Text(body, style: const TextStyle(color: RC.text2, height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.t('common.cancel'), style: const TextStyle(color: RC.text2))),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44), backgroundColor: danger ? RC.bad : null),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<void> confirmSignOut(BuildContext context) async {
  final session = context.session;
  if (await confirmDialog(context, title: context.t('acc.logoutAsk'), action: context.t('common.logout'))) await session.signOut();
}

/// Required by both app stores. Store owners send a request instead, because the store closes with them.
Future<void> deleteAccountFlow(BuildContext context, {bool owner = false}) async {
  final session = context.session;
  final ok = await confirmDialog(context,
      title: context.t('acc.deleteTitle'), body: context.t(owner ? 'acc.deleteOwner' : 'acc.deleteBody'), action: context.t('acc.delete'), danger: true);
  if (!ok || !context.mounted) return;
  final deleted = await guarded(context, session.deleteAccount);
  if (deleted == false && context.mounted) toast(context, context.t('acc.deleteSent'));
}

/// Terms, returns and privacy texts. The admin edits the first two in the dashboard.
void showPolicies(BuildContext context) {
  final config = context.session.config;
  String? text(String k) {
    final v = (config['${k}_${context.lang}'] ?? config['${k}_ar']) as String?;
    return v == null || v.trim().isEmpty ? null : v;
  }

  final sections = [
    ('acc.termsTitle', text('terms')),
    ('acc.returns', text('returns')),
    ('acc.privacy', context.t('acc.privacyBody')),
  ];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .95,
      builder: (c, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(24, 0, 24, 32), children: [
        for (final (title, body) in sections)
          if (body != null) ...[
            const SizedBox(height: 14),
            Text(c.t(title), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: RC.text2, height: 1.75)),
          ],
      ]),
    ),
  );
}

/// Demo builds only: try the same app against a real server without rebuilding it.
Future<void> showServerDialog(BuildContext context) async {
  final session = context.session;
  final url = TextEditingController(text: session.api.baseUrl);
  String? error;
  var busy = false;

  final chosen = await showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(builder: (c, set) {
      Future<void> save() async {
        final v = url.text.trim().replaceFirst(RegExp(r'/+$'), '');
        if (v.isNotEmpty) {
          if (!RegExp(r'^https?://.+/api/v1$').hasMatch(v)) return set(() => error = c.t('server.bad'));
          set(() => busy = true);
          try {
            await ApiClient(app: session.api.app, baseUrl: v).get('/app-config');
          } on ApiException {
            if (!c.mounted) return;
            return set(() {
              busy = false;
              error = c.t('server.failed');
            });
          }
        }
        if (c.mounted) Navigator.pop(c, v);
      }

      return AlertDialog(
        title: Text(c.t('server.title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.t('server.body'), style: const TextStyle(color: RC.text2, height: 1.6)),
          const SizedBox(height: 14),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(controller: url, keyboardType: TextInputType.url, autocorrect: false, decoration: InputDecoration(hintText: 'https://…/api/v1', errorText: error, errorMaxLines: 3)),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(c.t('common.cancel'), style: const TextStyle(color: RC.text2))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: busy ? null : save,
            child: busy ? const ButtonSpinner() : Text(c.t('common.save')),
          ),
        ],
      );
    }),
  );
  if (chosen != null) await session.useServer(chosen);
}

// ── Subscription

int? _daysLeft(Map<String, dynamic>? sub) {
  final end = DateTime.tryParse('${sub?['ends_at']}');
  return end == null ? null : (end.difference(DateTime.now()).inHours / 24).ceil();
}

/// Warns during the last seven days and after the end; takes no space otherwise.
class SubscriptionAlert extends StatelessWidget {
  const SubscriptionAlert({super.key, this.margin = const EdgeInsets.fromLTRB(16, 12, 16, 0)});
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final sub = session.subscription;
    final days = _daysLeft(sub);
    if (sub == null || days == null) return const SizedBox.shrink();
    final ended = sub['valid'] != true;
    if (!ended && days > 7) return const SizedBox.shrink();
    final color = ended ? RC.bad : RC.warn;
    return Padding(
      padding: margin,
      child: Panel(
        color: ended ? RC.badSoft : RC.warnSoft,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
        child: Row(children: [
          Icon(ended ? Icons.error_outline_rounded : Icons.schedule_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ended ? context.t('sub.ended') : '${context.t('sub.endsIn')} $days ${context.t('sub.days')}', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
              Text(context.t(ended && session.api.app == 'store' ? 'sub.endedStore' : 'sub.renewHint'), style: const TextStyle(fontSize: 12.5, color: RC.text2, height: 1.5)),
            ]),
          ),
          if (session.supportPhone != null)
            IconButton(tooltip: context.t('stat.support'), onPressed: () => callPhone(session.supportPhone), icon: Icon(Icons.call_rounded, color: color)),
        ]),
      ),
    );
  }
}

/// Plan, end date and days left. Takes no space when the account has no subscription.
class SubscriptionCard extends StatelessWidget {
  const SubscriptionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final sub = context.watch<Session>().subscription;
    final end = DateTime.tryParse('${sub?['ends_at']}');
    if (sub == null || end == null) return const SizedBox.shrink();
    final valid = sub['valid'] == true;
    final plan = sub['plan'] as Map<String, dynamic>?;
    final limits = [
      if (plan?['max_parts'] != null) '${plan!['max_parts']} ${context.t('app.parts')}',
      if (plan?['max_drivers'] != null) '${plan!['max_drivers']} ${context.t('app.drivers')}',
    ];
    return Panel(
      color: RC.ink800,
      child: Row(children: [
        const BrandMark(size: 44, background: RC.ink700),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${context.t('sub.title')}${plan == null ? '' : ' · ${context.i18n.pick(plan, 'name')}'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(valid ? '${context.t('sub.until')} ${Fmt.date(end, context.lang)}' : context.t('sub.ended'), style: TextStyle(color: valid ? RC.ink200 : const Color(0xFFFF9B8F), fontSize: 13)),
            if (limits.isNotEmpty) Text(limits.join(' · '), style: const TextStyle(color: RC.ink300, fontSize: 12)),
          ]),
        ),
        if (valid)
          Column(children: [
            Text('${_daysLeft(sub)}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700, height: 1.1)),
            Text(context.t('sub.days'), style: const TextStyle(color: RC.ink300, fontSize: 12)),
          ]),
      ]),
    );
  }
}

// ── Notifications

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, required this.onOpen, this.color});

  /// Opens the screen a notification is about (same handler as a tapped system notification).
  final void Function(Map<String, dynamic> data) onOpen;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<PushService>().unread;
    return IconButton(
      tooltip: context.t('common.notifications'),
      icon: Badge(isLabelVisible: unread > 0, label: Text(unread > 9 ? '9+' : '$unread'), backgroundColor: RC.accent, child: Icon(Icons.notifications_none_rounded, color: color)),
      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => NotificationsScreen(onOpen: onOpen))),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.onOpen});
  final void Function(Map<String, dynamic> data) onOpen;
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification>? _rows;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.api.get('/${context.api.app}/notifications', query: {'per_page': 50});
      if (!mounted) return;
      setState(() {
        _rows = res.list.map(AppNotification.new).toList();
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _read(String id) async {
    await context.push.markRead(id);
    if (mounted) await _load();
  }

  static IconData _icon(String type) => switch (type.split('.').first) {
        'order' => Icons.receipt_long_outlined,
        'delivery' => Icons.local_shipping_outlined,
        'stock' => Icons.inventory_2_outlined,
        'vehicle' => Icons.build_outlined,
        'subscription' || 'application' || 'account' => Icons.workspace_premium_outlined,
        'support' || 'ticket' => Icons.forum_outlined,
        'announcement' => Icons.campaign_outlined,
        _ => Icons.notifications_none_rounded,
      };

  Widget _tile(AppNotification n) => Panel(
        padding: const EdgeInsets.all(14),
        onTap: () {
          if (!n.read) _read('${n.id}');
          if (n.data.isNotEmpty) widget.onOpen({'type': n.type, ...n.data});
        },
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: n.read ? RC.surface2 : RC.accentSoft, borderRadius: BorderRadius.circular(11)),
            child: Icon(_icon(n.type), size: 20, color: n.read ? RC.text3 : RC.accentInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w700)),
              if (n.body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(n.body, style: const TextStyle(color: RC.text2, fontSize: 13, height: 1.5))),
              const SizedBox(height: 4),
              Text(Fmt.ago(n.at, context.lang), style: const TextStyle(color: RC.text3, fontSize: 12)),
            ]),
          ),
          if (!n.read) Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6), decoration: const BoxDecoration(color: RC.accent, shape: BoxShape.circle)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('common.notifications')),
        actions: [if (rows?.any((n) => !n.read) ?? false) TextButton(onPressed: () => _read('all'), child: Text(context.t('notif.readAll')))],
      ),
      body: switch (rows) {
        null when _error != null => EmptyState(
            icon: Icons.wifi_off_rounded,
            title: _error!.display,
            action: OutlinedButton(onPressed: _load, child: Text(context.t('common.retry'))),
          ),
        null => const Center(child: CircularProgressIndicator()),
        [] => EmptyState(icon: Icons.notifications_none_rounded, title: context.t('notif.empty'), subtitle: context.t('notif.emptySub')),
        _ => RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: rows.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _tile(rows[i]),
            ),
          ),
      },
    );
  }
}

// ── Account pages

/// Photo, name and phone at the top of every account page.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, this.subtitle, this.onTap});
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Session>().user ?? const {};
    return Panel(
      onTap: onTap,
      child: Row(children: [
        Avatar(name: '${u['name'] ?? ''}', url: u['avatar'] as String?, size: 56),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${u['name'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            if (u['phone'] != null) Mono('${u['phone']}', color: RC.text2),
            if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: RC.text3)),
          ]),
        ),
        if (u['google_linked'] == true) const Tooltip(message: 'Google', child: GoogleLogo(size: 18)),
        if (onTap != null) const Padding(padding: EdgeInsetsDirectional.only(start: 12), child: Icon(Icons.edit_outlined, size: 19, color: RC.text3)),
      ]),
    );
  }
}

/// Language, support, policies, sign out and account deletion: the same list ends every account page.
class AccountFooter extends StatelessWidget {
  const AccountFooter({super.key, this.owner = false, this.canDelete = true});
  final bool owner;

  /// Staff accounts belong to the store and are removed by its owner.
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final rows = <(IconData, String, VoidCallback, String?, bool)>[
      (Icons.translate_rounded, 'common.language', context.i18n.toggle, context.i18n.isAr ? 'English' : 'العربية', false),
      if (session.supportPhone != null) (Icons.headset_mic_outlined, 'stat.support', () => callPhone(session.supportPhone), null, false),
      (Icons.shield_outlined, 'acc.terms', () => showPolicies(context), null, false),
      (Icons.logout_rounded, 'common.logout', () => confirmSignOut(context), null, false),
      if (canDelete) (Icons.delete_outline_rounded, 'acc.delete', () => deleteAccountFlow(context, owner: owner), null, true),
    ];
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(children: [
        for (final (i, (icon, label, onTap, value, danger)) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1, indent: 56),
          ListTile(
            leading: Icon(icon, color: danger ? RC.bad : RC.text2, size: 22),
            title: Text(context.t(label), style: TextStyle(color: danger ? RC.bad : RC.text1, fontWeight: FontWeight.w500)),
            trailing: value == null ? null : Text(value, style: const TextStyle(color: RC.text3, fontSize: 13.5)),
            onTap: onTap,
          ),
        ],
      ]),
    );
  }
}
