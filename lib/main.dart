import 'package:material_ui/material_ui.dart';
import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/pages/home_page.dart';
import 'package:hef_mobile/pages/compare_page.dart';
import 'package:hef_mobile/pages/login_page.dart';
import 'package:hef_mobile/pages/profile_page.dart';
import 'package:hef_mobile/pages/register_page.dart';
import 'package:hef_mobile/pages/reactivate_page.dart';
import 'package:hef_mobile/pages/recipe_discover_page.dart';
import 'package:hef_mobile/pages/change_password_page.dart';
import 'package:hef_mobile/pages/ingredients_page.dart';
import 'package:hef_mobile/pages/ingredient_form_page.dart';
import 'package:hef_mobile/pages/product_detail_page.dart';
import 'package:hef_mobile/pages/product_discover_page.dart';
import 'package:hef_mobile/pages/product_form_page.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/services/ingredient_api.dart';
import 'package:hef_mobile/services/ingredient_transport.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:hef_mobile/services/product_transport.dart';
import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:provider/provider.dart';

void main() {
  final apiClient = ApiClient();
  runApp(HefMobileApp(apiClient: apiClient));
}

class HefMobileApp extends StatefulWidget {
  const HefMobileApp({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<HefMobileApp> createState() => _HefMobileAppState();
}

class _HefMobileAppState extends State<HefMobileApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: widget.apiClient),
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(widget.apiClient),
        ),
        Provider<IngredientApi>(
          create: (context) {
            String? token() => context.read<AuthState>().token;
            return IngredientApi(
              ingredientTransportFor(widget.apiClient, token),
              upload: ingredientUploadTransportFor(widget.apiClient, token),
            );
          },
        ),
        Provider<ProductApi>(
          create: (context) => ProductApi(
            productTransportFor(
              widget.apiClient,
              () => context.read<AuthState>().token,
            ),
          ),
        ),
      ],
      child: MaterialApp(
        title: "HEF Mobile",
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: _themeMode,
        debugShowCheckedModeBanner: false,
        initialRoute: AppRoutes.home,
        routes: {
          AppRoutes.home: (_) => HomePage(
            themeMode: _themeMode,
            onThemeModeChanged: _setThemeMode,
          ),
          AppRoutes.login: (_) => const LoginPage(),
          AppRoutes.register: (_) => const RegisterPage(),
          AppRoutes.reactivate: (_) => const ReactivatePage(),
          AppRoutes.changePassword: (_) => const ChangePasswordPage(),
          AppRoutes.compare: (_) => const ComparePage(),
          AppRoutes.profile: (_) => const ProfilePage(),
          AppRoutes.recipeDiscover: (_) => const RecipeDiscoverPage(),
          AppRoutes.recipeSaved: (_) => const RecipeDiscoverPage.saved(),
          AppRoutes.ingredients: (_) => const IngredientsPage(),
          AppRoutes.ingredientForm: (context) => IngredientFormPage(
            ingredient:
                ModalRoute.of(context)?.settings.arguments as Ingredient?,
          ),
          AppRoutes.productDiscover: (context) => ProductDiscoverPage(
            openScannerOnStart:
                ModalRoute.of(context)?.settings.arguments == true,
          ),
          AppRoutes.productShelf: (_) =>
              const ProductDiscoverPage(shelfOnly: true),
          AppRoutes.productDetail: (context) {
            final args = ModalRoute.of(context)?.settings.arguments;
            if (args is Product) {
              return ProductDetailPage(
                barcode: args.barcode,
                initialProduct: args,
              );
            }
            return ProductDetailPage(barcode: (args as String?) ?? '');
          },
          AppRoutes.productForm: (context) => ProductFormPage(
            product: ModalRoute.of(context)?.settings.arguments as Product?,
          ),
        },
      ),
    );
  }

  void _setThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }
}

// === APP COLOR THEMES ===
final lightTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'SpaceGrotesk',
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF32694A),
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF32694A),
        secondary: const Color(0xFF477A52),
        secondaryContainer: const Color(0xFFDDEBD4),
        surface: const Color(0xFFFFFFFF),
        onSurface: const Color(0xFF21352A),
        onSurfaceVariant: const Color(0xFF617064),
        outline: const Color(0xFFD9E2D6),
      ),
  scaffoldBackgroundColor: const Color(0xFFF7F7F0),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFF7F7F0),
    foregroundColor: Color(0xFF21352A),
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(
      fontFamily: 'SpaceGrotesk',
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 28 / 20,
      color: Color(0xFF21352A),
    ),
  ),
  extensions: const [
    HefAccentColors(
      yellow: Color(0xFFFFD681),
      blue: Color(0xFFBDF3FA),
      green: Color(0xFFAAEB8C),
      pink: Color(0xFFEBD4DE),
      orange: Color(0xFFFF6B5E),
    ),
  ],
);

final darkTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'SpaceGrotesk',
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF4AAB72),
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF4AAB72),
        onPrimary: const Color(0xFF0F1A14),
        secondary: const Color(0xFF73CD97),
        secondaryContainer: const Color(0xFF31553F),
        surface: const Color(0xFF17251D),
        onSurface: const Color(0xFFEAF0EB),
        onSurfaceVariant: const Color(0xFFA0ABA3),
        outline: const Color(0xFF1B3226),
      ),
  scaffoldBackgroundColor: const Color(0xFF0F1A14),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF0F1A14),
    foregroundColor: Color(0xFFEAF0EB),
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: TextStyle(
      fontFamily: 'SpaceGrotesk',
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 28 / 20,
      color: Color(0xFFEAF0EB),
    ),
  ),
  extensions: const [
    HefAccentColors(
      yellow: Color(0xFF3A2F19),
      blue: Color(0xFF203D41),
      green: Color(0xFF263C1B),
      pink: Color(0xFF462535),
      orange: Color(0xFFFF8A65),
    ),
  ],
);
