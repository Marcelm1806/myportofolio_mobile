import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  final auth = context.read<AuthState>();
  if (auth.isLoggedIn) return true;
  final result = await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => const LoginScreen()));
  return result == true && auth.isLoggedIn;
}

Future<void> toggleSession(BuildContext context) async {
  final auth = context.read<AuthState>();
  if (!auth.isLoggedIn) {
    await ensureLoggedIn(context);
    return;
  }
  var message = 'You are logged out.';
  try {
    await auth.logout();
  } on ApiException catch (e) {
    if (e.statusCode != 401) {
      message =
          'Signed out on this device. The server could not confirm logout.';
    }
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
