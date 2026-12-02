import 'package:material_ui/material_ui.dart';
import 'package:hef_mobile/pages/login_page.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;

  final bool? loggedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => const LoginPage(),
    ),
  );

  return loggedIn ?? false;
}
