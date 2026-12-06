import 'package:material_ui/material_ui.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;

  await Navigator.of(context).pushNamed<dynamic>(AppRoutes.login);
  return context.mounted && context.read<AuthState>().isLoggedIn;
}
