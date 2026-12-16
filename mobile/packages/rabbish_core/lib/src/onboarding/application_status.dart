import 'dart:async';

import 'package:flutter/material.dart';

import '../account_widgets.dart';
import '../api_client.dart';
import '../brand.dart';
import '../format.dart';
import '../i18n.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';
import 'application_form.dart';

/// Shown to store owners and drivers while the admin reviews the request. It re-checks by itself, and
/// RabbishApp opens the app as soon as the account is active.
class ApplicationStatusScreen extends StatefulWidget {
  const ApplicationStatusScreen({super.key});
  @override
  State<ApplicationStatusScreen> createState() => _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> with SingleTickerProviderStateMixin {
  late final _gear = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  Timer? _timer;
  StreamSubscription<void>? _events;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _check());
    _events = context.push.events.stream.listen((_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _events?.cancel();
    _gear.dispose();
    super.dispose();
  }

  Future<void> _check({bool byHand = false}) async {
    final session = context.session;
    if (byHand) setState(() => _busy = true);
    try {
      await session.refresh();
      if (byHand && mounted && session.step == 'pending') toast(context, context.t('stat.still'));
    } on ApiException catch (e) {
      if (byHand && mounted) toast(context, e.display);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _demoApprove() async {
    await guarded(context, () => context.api.post('/demo/approve'));
    if (mounted) await _check();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.session;
    final app = session.application ?? const <String, dynamic>{};
    final rejected = session.step == 'rejected';
    final contacted = app['contacted_at'] != null;
    final plan = app['plan'] as Map<String, dynamic>?;
    final sentAt = DateTime.tryParse('${app['created_at']}');
    final contactedAt = DateTime.tryParse('${app['contacted_at']}');
    final state = rejected ? 'rejected' : (contacted ? 'contacted' : 'pending');
    final phone = session.supportPhone;

    return Scaffold(
      appBar: AppBar(actions: [
        const LanguageButton(),
        IconButton(tooltip: context.t('common.logout'), icon: const Icon(Icons.logout_rounded, size: 20), onPressed: () => confirmSignOut(context)),
      ]),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _check(byHand: true),
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
            Center(
              child: rejected
                  ? Container(
                      width: 92,
                      height: 92,
                      decoration: const BoxDecoration(color: RC.badSoft, shape: BoxShape.circle),
                      child: const Icon(Icons.assignment_late_outlined, color: RC.bad, size: 44),
                    )
                  : AnimatedBuilder(animation: _gear, builder: (_, __) => BrandMark(size: 92, turn: _gear.value)),
            ),
            const SizedBox(height: 24),
            Text(context.t('stat.$state'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(context.t('stat.${state}Sub'), textAlign: TextAlign.center, style: const TextStyle(color: RC.text2, height: 1.65)),
            const SizedBox(height: 26),
            if (rejected && app['rejection_reason'] != null) ...[
              Panel(
                color: RC.badSoft,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.t('stat.reason'), style: const TextStyle(color: RC.bad, fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('${app['rejection_reason']}', style: const TextStyle(height: 1.6)),
                ]),
              ),
              const SizedBox(height: 16),
            ],
            if (!rejected)
              Panel(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
                child: Timeline(steps: [
                  (context.t('stat.t1'), sentAt == null ? '' : Fmt.dateTime(sentAt, context.lang), true),
                  (context.t('stat.t2'), contactedAt == null ? '' : Fmt.dateTime(contactedAt, context.lang), contacted),
                  (context.t('stat.t3'), '', false),
                ]),
              ),
            if (plan != null && !rejected) ...[
              const SizedBox(height: 18),
              Text(context.t('stat.plan'), style: const TextStyle(fontSize: 13, color: RC.text2)),
              const SizedBox(height: 8),
              PlanTile(plan: plan, selected: true),
            ],
            const SizedBox(height: 22),
            if (rejected)
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ApplicationFormScreen(previous: (app['data'] as Map?)?.cast<String, dynamic>() ?? const {}),
                )),
                icon: const Icon(Icons.edit_outlined, size: 19),
                label: Text(context.t('stat.again')),
              )
            else
              FilledButton(onPressed: _busy ? null : () => _check(byHand: true), child: _busy ? const ButtonSpinner() : Text(context.t('stat.refresh'))),
            if (phone != null && phone.isNotEmpty) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(onPressed: () => callPhone(phone), icon: const Icon(Icons.call_outlined, size: 19), label: Text(context.t('stat.support'))),
            ],
            if (context.api.isMock && !rejected) ...[
              const SizedBox(height: 18),
              TextButton.icon(
                onPressed: _demoApprove,
                icon: const Icon(Icons.science_outlined, size: 18),
                label: Text(context.t('stat.demo')),
                style: TextButton.styleFrom(foregroundColor: RC.warn),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
