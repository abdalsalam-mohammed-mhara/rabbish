import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rabbish_core/rabbish_core.dart';

import 'cart.dart';
import 'customer_data.dart';
import 'screens/shell.dart';

Future<void> main() async {
  await RabbishApp.init();
  runApp(RabbishApp(
    app: 'customer',
    titleKey: 'app.customer',
    extraProviders: [
      ChangeNotifierProvider(create: (_) => CartController()),
      ChangeNotifierProvider(create: (c) => CustomerData(c.read<Session>().api)),
    ],
    signedOut: (_) => WelcomeScreen(app: 'customer', alternative: (_) => const PhoneSignInScreen()),
    signedIn: (_) => const CustomerShell(),
  ));
}
