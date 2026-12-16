import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'location_tracker.dart';
import 'screens/shell.dart';

Future<void> main() async {
  await RabbishApp.init();
  runApp(RabbishApp(
    app: 'driver',
    titleKey: 'app.driver',
    extraProviders: [ChangeNotifierProvider(create: (_) => LocationTracker())],
    signedOut: (_) => WelcomeScreen(
      app: 'driver',
      // Drivers added by their store sign in with the phone and password the store gave them.
      alternative: (_) => const StaffLoginScreen(titleKey: 'auth.driverLogin', subtitleKey: 'auth.driverSub', demoAccounts: [('+218912005000', 'علي الورفلي')]),
    ),
    signedIn: (_) => const DriverShell(),
  ));
}
