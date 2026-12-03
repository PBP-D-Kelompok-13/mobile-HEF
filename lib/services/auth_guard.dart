import 'package:material_ui/material_ui.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;

  final bool? loggedIn = await Navigator.of(context).pushNamed<bool>(
    AppRoutes.login,
  );

  return loggedIn ?? false;
}
