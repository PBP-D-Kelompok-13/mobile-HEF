import 'package:material_ui/material_ui.dart';
import 'package:hef_mobile/pages/home_page.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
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
      ],
      child: MaterialApp(
        title: "HEF Mobile",
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: _themeMode,
        debugShowCheckedModeBanner: false,
        home: HomePage(
          themeMode: _themeMode,
          onThemeModeChanged: _setThemeMode,
        ),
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
  extensions: const [
    HefAccentColors(
      yellow: Color(0xFFFFD681),
      blue: Color(0xFFBDF3FA),
      green: Color(0xFFAAEB8C),
      pink: Color(0xFFEBD4DE),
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
  extensions: const [
    HefAccentColors(
      yellow: Color(0xFF3A2F19),
      blue: Color(0xFF203D41),
      green: Color(0xFF263C1B),
      pink: Color(0xFF462535),
    ),
  ],
);

class HefAccentColors extends ThemeExtension<HefAccentColors> {
  const HefAccentColors({
    required this.yellow,
    required this.blue,
    required this.green,
    required this.pink,
  });

  final Color yellow;
  final Color blue;
  final Color green;
  final Color pink;

  @override
  HefAccentColors copyWith({
    Color? yellow,
    Color? blue,
    Color? green,
    Color? pink,
  }) {
    return HefAccentColors(
      yellow: yellow ?? this.yellow,
      blue: blue ?? this.blue,
      green: green ?? this.green,
      pink: pink ?? this.pink,
    );
  }

  @override
  HefAccentColors lerp(ThemeExtension<HefAccentColors>? other, double t) {
    if (other is! HefAccentColors) return this;

    return HefAccentColors(
      yellow: Color.lerp(yellow, other.yellow, t)!,
      blue: Color.lerp(blue, other.blue, t)!,
      green: Color.lerp(green, other.green, t)!,
      pink: Color.lerp(pink, other.pink, t)!,
    );
  }
}
