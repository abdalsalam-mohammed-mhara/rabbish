import 'package:flutter/material.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'screens/shell.dart';

Future<void> main() async {
  await RabbishApp.init();
  runApp(RabbishApp(
    app: 'store',
    titleKey: 'app.store',
    signedOut: (_) => WelcomeScreen(
      app: 'store',
      alternative: (_) => const StaffLoginScreen(
        titleKey: 'auth.staffLogin',
        subtitleKey: 'auth.staffSub',
        // Demo personas show role-based access: each role sees different tabs and actions.
        demoAccounts: [
          ('+218912000001', 'مالك · Owner'),
          ('+218912000200', 'مدير · Manager'),
          ('+218912000300', 'مخزون · Inventory'),
          ('+218912000400', 'مبيعات · Sales'),
        ],
      ),
    ),
    signedIn: (_) => const StoreShell(),
  ));
}
