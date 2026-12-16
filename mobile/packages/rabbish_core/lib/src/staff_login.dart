import 'package:flutter/material.dart';

import 'api_client.dart';
import 'brand.dart';
import 'i18n.dart';
import 'onboarding/phone_code.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

/// Phone + password for accounts created by the admin or a store owner (staff, store drivers).
/// Everyone else joins with Google from the welcome screen.
class StaffLoginScreen extends StatefulWidget {
  const StaffLoginScreen({super.key, required this.titleKey, required this.subtitleKey, this.demoAccounts = const []});
  final String titleKey;
  final String subtitleKey;

  /// Offered in demo builds only.
  final List<(String phone, String label)> demoAccounts;

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = libyanPhone(_login.text);
    if (phone == null) return setState(() => _error = context.t('phone.invalid'));
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = context.session;
    try {
      final res = (await context.api.post('/auth/login', {'login': phone, 'password': _password.text, 'app': context.api.app, 'device_name': '${context.api.app}-app'})).map;
      await session.signIn(res['token'] as String, res['user'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.display);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: AutofillGroup(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
              Text(context.t(widget.titleKey), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(context.t(widget.subtitleKey), style: const TextStyle(color: RC.text2, height: 1.6)),
              const SizedBox(height: 26),
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: ErrorBox(_error!)),
              PhoneField(controller: _login),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: context.t('common.password'),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _obscure = !_obscure)),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const ButtonSpinner() : Text(context.t('auth.signIn'))),
              if (context.api.isMock && widget.demoAccounts.isNotEmpty) ...[
                const SizedBox(height: 28),
                const Align(alignment: AlignmentDirectional.centerStart, child: DemoBanner()),
                const SizedBox(height: 12),
                Text(context.lang == 'ar' ? 'حسابات تجريبية – كلمة المرور: password' : 'Demo accounts – password: password', style: const TextStyle(color: RC.text2, fontSize: 13)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (phone, label) in widget.demoAccounts)
                    ActionChip(
                      label: Text(label),
                      onPressed: () {
                        _login.text = phone.replaceFirst('+218', '');
                        _password.text = 'password';
                        _submit();
                      },
                    ),
                ]),
              ],
            ]),
          ),
        ),
      );
}
