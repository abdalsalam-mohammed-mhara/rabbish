import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api_client.dart';
import '../brand.dart';
import '../i18n.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets.dart';

/// '091 234 5678', '91-2345678', '+218912345678' … → '+218912345678', or null when it is not a Libyan mobile.
String? libyanPhone(String input) {
  var d = input.replaceAll(RegExp(r'\D'), '');
  d = d.replaceFirst(RegExp(r'^(00)?218'), '').replaceFirst(RegExp(r'^0'), '');
  return RegExp(r'^9[1-5]\d{7}$').hasMatch(d) ? '+218$d' : null;
}

/// Phone entry with the fixed +218 prefix, always left-to-right.
class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, this.error, this.onSubmitted, this.autofocus = false});
  final TextEditingController controller;
  final String? error;
  final VoidCallback? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmitted?.call(),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d +]')), LengthLimitingTextInputFormatter(17)],
          style: const TextStyle(fontSize: 19, letterSpacing: 1.2, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: context.t('auth.phoneHint'),
            errorText: error,
            errorMaxLines: 2,
            prefixIcon: const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Text('🇱🇾  +218', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
      );
}

/// Six boxes drawn over one hidden field, so paste, autofill and deletion behave normally.
class CodeField extends StatefulWidget {
  const CodeField({super.key, required this.controller, required this.onCompleted, this.length = 6, this.error = false, this.enabled = true});
  final TextEditingController controller;
  final ValueChanged<String> onCompleted;
  final int length;
  final bool error;
  final bool enabled;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
    widget.controller.addListener(_redraw);
  }

  void _redraw() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 62,
        child: Stack(children: [
          Row(children: [
            for (var i = 0; i < widget.length; i++) ...[
              if (i > 0) SizedBox(width: i == widget.length ~/ 2 ? 16 : 8),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i < text.length ? RC.surface : RC.surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: widget.error ? RC.bad : (_focus.hasFocus && i == text.length.clamp(0, widget.length - 1) ? RC.accent : RC.lineStrong),
                      width: widget.error || (_focus.hasFocus && i == text.length.clamp(0, widget.length - 1)) ? 2 : 1,
                    ),
                  ),
                  child: Text(i < text.length ? text[i] : '', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ]),
          Positioned.fill(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              autofocus: true,
              showCursor: false,
              enableInteractiveSelection: false,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(widget.length)],
              style: const TextStyle(color: Colors.transparent, fontSize: 1),
              decoration: const InputDecoration(filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, disabledBorder: InputBorder.none, counterText: ''),
              onChanged: (v) {
                if (v.length == widget.length) widget.onCompleted(v);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Customers without Google: the phone number itself is the account.
class PhoneSignInScreen extends StatelessWidget {
  const PhoneSignInScreen({super.key});
  @override
  Widget build(BuildContext context) => const _PhoneFlow(linking: false);
}

/// Right after "Continue with Google": the account needs a confirmed phone number before anything else.
class VerifyPhoneScreen extends StatelessWidget {
  const VerifyPhoneScreen({super.key});
  @override
  Widget build(BuildContext context) => const _PhoneFlow(linking: true);
}

class _PhoneFlow extends StatefulWidget {
  const _PhoneFlow({required this.linking});

  /// true: attach the phone to the signed-in Google account; false: sign in with the phone alone.
  final bool linking;
  @override
  State<_PhoneFlow> createState() => _PhoneFlowState();
}

class _PhoneFlowState extends State<_PhoneFlow> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  String? _sentTo;
  bool _isNew = false;
  bool _byEmail = false;
  String? _devCode;
  bool _busy = false;
  String? _error;
  int _wait = 0;
  Timer? _timer;

  String get _base => widget.linking ? '/auth/phone' : '/auth/otp';

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_phone, _code, _name]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() fn) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.display);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send({bool again = false}) => _run(() async {
        final phone = _sentTo ?? libyanPhone(_phone.text);
        if (phone == null) {
          setState(() => _error = context.t('phone.invalid'));
          return;
        }
        final res = (await context.api.post('$_base/request', {'phone': phone})).map;
        if (!mounted) return;
        setState(() {
          _sentTo = phone;
          _isNew = res['is_new'] == true;
          _byEmail = res['channel'] == 'email';
          _devCode = res['dev_code'] as String?;
          _code.clear();
          _wait = 45;
        });
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted || _wait <= 1) t.cancel();
          if (mounted) setState(() => _wait--);
        });
        if (again) toast(context, context.t('code.resent'));
      });

  Future<void> _verify() => _run(() async {
        if (_code.text.length < 6) return;
        final session = context.session;
        try {
          final res = (await context.api.post('$_base/verify', {
            'phone': _sentTo,
            'code': _code.text,
            'device_name': '${context.api.app}-app',
            if (!widget.linking && _isNew && _name.text.trim().isNotEmpty) 'name': _name.text.trim(),
          }))
              .map;
          final user = res['user'] as Map<String, dynamic>;
          // A new token means the number belonged to an older account of the same person.
          final token = res['token'] as String?;
          token == null ? await session.update(user) : await session.signIn(token, user);
        } on ApiException {
          _code.clear();
          rethrow;
        }
      });

  @override
  Widget build(BuildContext context) {
    final user = context.session.user;
    final onCode = _sentTo != null;
    return PopScope(
      canPop: !onCode && !widget.linking,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && onCode) _changeNumber();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: onCode ? BackButton(onPressed: _changeNumber) : null,
          actions: [if (widget.linking) TextButton(onPressed: context.session.signOut, child: Text(context.t('common.logout'), style: const TextStyle(color: RC.text2)))],
        ),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 12, 24, 24), children: [
            if (widget.linking && user != null && !onCode) ...[_GoogleIdentity(user: user), const SizedBox(height: 26)],
            Text(context.t(onCode ? 'code.title' : 'phone.title'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (onCode)
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${context.t(_byEmail ? 'code.sentEmail' : 'code.sent')} '),
                  // Isolated so the + stays in front of the number inside Arabic text.
                  TextSpan(text: '\u2066$_sentTo\u2069', style: const TextStyle(color: RC.text1, fontWeight: FontWeight.w600)),
                ]),
                style: const TextStyle(color: RC.text2, height: 1.6),
              )
            else
              Text(context.t(context.api.app == 'customer' ? 'phone.sub' : 'phone.subApply'), style: const TextStyle(color: RC.text2, height: 1.6)),
            const SizedBox(height: 26),
            if (!onCode) ...[
              PhoneField(controller: _phone, error: _error, autofocus: true, onSubmitted: _send),
              const SizedBox(height: 18),
              FilledButton(onPressed: _busy ? null : _send, child: _busy ? const ButtonSpinner() : Text(context.t('auth.sendCode'))),
            ] else ...[
              if (_isNew && !widget.linking) ...[
                TextField(controller: _name, textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name], decoration: InputDecoration(labelText: context.t('auth.yourName'))),
                const SizedBox(height: 16),
              ],
              CodeField(controller: _code, error: _error != null, enabled: !_busy, onCompleted: (_) => _verify()),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: RC.bad))),
              if (_devCode != null) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TestCodeButton(
                    _devCode!,
                    onTap: () {
                      _code.text = _devCode!;
                      _verify();
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(onPressed: _busy ? null : _verify, child: _busy ? const ButtonSpinner() : Text(context.t('auth.verify'))),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TextButton(onPressed: _changeNumber, child: Text(context.t('code.change'), style: const TextStyle(color: RC.text2))),
                TextButton(
                  onPressed: _wait > 0 || _busy ? null : () => _send(again: true),
                  child: Text(_wait > 0 ? '${context.t('code.resendIn')} $_wait' : context.t('auth.resend')),
                ),
              ]),
            ],
          ]),
        ),
      ),
    );
  }

  void _changeNumber() => setState(() {
        _sentTo = null;
        _error = null;
        _code.clear();
        _timer?.cancel();
      });
}

class _GoogleIdentity extends StatelessWidget {
  const _GoogleIdentity({required this.user});
  final Map<String, dynamic> user;
  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Avatar(name: '${user['name']}', url: user['avatar'] as String?, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${user['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
              if (user['email'] != null) Text('${user['email']}', style: const TextStyle(color: RC.text3, fontSize: 13), overflow: TextOverflow.ellipsis),
            ]),
          ),
          const GoogleLogo(size: 18),
        ]),
      );
}

/// Fills in a code that only demo and development servers reveal. A production server never sends one.
class TestCodeButton extends StatelessWidget {
  const TestCodeButton(this.code, {super.key, required this.onTap});
  final String code;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(backgroundColor: RC.warnSoft, foregroundColor: RC.warn, padding: const EdgeInsets.symmetric(horizontal: 14)),
        icon: const Icon(Icons.science_outlined, size: 17),
        label: Text('${context.t(context.api.isMock ? 'code.demo' : 'code.dev')}: $code'),
        onPressed: onTap,
      );
}
