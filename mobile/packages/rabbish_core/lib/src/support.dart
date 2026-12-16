import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api_client.dart';
import 'format.dart';
import 'i18n.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

/// Conversations between a customer and a store. Used by both apps: the endpoints differ only in the
/// prefix (`/customer/tickets`, `/store/tickets`).
class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key, this.newTicket});

  /// Customers can start a conversation; stores only answer.
  final WidgetBuilder? newTicket;

  static const _tone = {'open': 'pending', 'answered': 'active', 'closed': 'archived'};

  @override
  Widget build(BuildContext context) {
    final store = context.api.app == 'store';
    return Scaffold(
      appBar: AppBar(title: Text(context.t('account.support'))),
      body: AsyncView<List<Map<String, dynamic>>>(
        live: true,
        load: () async => (await context.api.get('/${context.api.app}/tickets', query: {'per_page': 50})).list,
        builder: (context, list, reload) => Column(children: [
          Expanded(
            child: list.isEmpty
                ? EmptyState(icon: Icons.forum_outlined, title: context.t('support.empty'), subtitle: context.t(store ? 'support.emptyStore' : 'support.emptySub'))
                : RefreshIndicator(
                    onRefresh: reload,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final t = list[i];
                        final other = store ? '${(t['customer'] as Map?)?['name'] ?? ''}' : context.i18n.pick(t['store'] as Map<String, dynamic>?, 'name');
                        return Panel(
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketThreadScreen(id: t['id'] as int, title: '${t['subject']}')));
                            unawaited(reload());
                          },
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text('${t['subject']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                              const SizedBox(width: 8),
                              StatusChip(_tone[t['status']] ?? 'archived', label: context.t('support.st.${t['status']}')),
                            ]),
                            const SizedBox(height: 6),
                            Text([if (other.isNotEmpty) other, context.t('support.kind.${t['kind']}')].join(' · '), style: const TextStyle(color: RC.text3, fontSize: 13)),
                          ]),
                        );
                      },
                    ),
                  ),
          ),
          if (newTicket != null)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: newTicket!));
                      unawaited(reload());
                    },
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    label: Text(context.t('support.new')),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class TicketThreadScreen extends StatefulWidget {
  const TicketThreadScreen({super.key, required this.id, this.title});
  final int id;
  final String? title;
  @override
  State<TicketThreadScreen> createState() => _TicketThreadScreenState();
}

class _TicketThreadScreenState extends State<TicketThreadScreen> {
  final _text = TextEditingController();
  Map<String, dynamic>? _ticket;
  ApiException? _error;
  StreamSubscription<void>? _events;
  Timer? _timer;
  bool _sending = false;

  String get _path => '/${context.api.app}/tickets/${widget.id}';

  @override
  void initState() {
    super.initState();
    _load();
    _events = context.push.events.stream.listen((_) => _load());
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _load());
  }

  @override
  void dispose() {
    _events?.cancel();
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await context.api.get(_path);
      if (mounted) setState(() => _ticket = res.map);
    } on ApiException catch (e) {
      if (mounted && _ticket == null) setState(() => _error = e);
    }
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await guarded(context, () => context.api.post('$_path/messages', {'body': body}));
    if (!mounted) return;
    if (ok != null) _text.clear();
    await _load();
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().user?['id'];
    final t = _ticket;
    final messages = ((t?['messages'] as List?) ?? const []).cast<Map<String, dynamic>>().reversed.toList();
    return Scaffold(
      appBar: AppBar(title: Text('${t?['subject'] ?? widget.title ?? ''}', overflow: TextOverflow.ellipsis)),
      body: Column(children: [
        Expanded(
          child: t == null
              ? (_error == null ? const Center(child: CircularProgressIndicator()) : EmptyState(icon: Icons.forum_outlined, title: _error!.display))
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, i) => _bubble(messages[i], me),
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 8, 10),
            decoration: const BoxDecoration(color: RC.surface, border: Border(top: BorderSide(color: RC.line))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(hintText: context.t('support.write')),
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                tooltip: context.t('support.send'),
                style: IconButton.styleFrom(backgroundColor: RC.accent, minimumSize: const Size(50, 50)),
                onPressed: t == null || _sending ? null : _send,
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bubble(Map<String, dynamic> m, dynamic me) {
    final sender = m['sender'] as Map<String, dynamic>?;
    final mine = sender?['id'] == me;
    final at = DateTime.tryParse('${m['created_at']}');
    return Align(
      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
        decoration: BoxDecoration(color: mine ? RC.ink800 : RC.surface, borderRadius: BorderRadius.circular(16), border: mine ? null : Border.all(color: RC.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!mine && sender?['name'] != null) Text('${sender!['name']}', style: const TextStyle(color: RC.accentInk, fontSize: 12, fontWeight: FontWeight.w600)),
          Text('${m['body']}', style: TextStyle(color: mine ? Colors.white : RC.text1, height: 1.55)),
          if (at != null) Text(Fmt.dateTime(at, context.lang), style: TextStyle(color: mine ? RC.ink300 : RC.text3, fontSize: 11)),
        ]),
      ),
    );
  }
}
