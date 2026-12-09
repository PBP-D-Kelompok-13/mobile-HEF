import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/models/user.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_guard.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _profileToken;
  Future<User>? _profileFuture;

  Future<User>? _profileForToken(String? token) {
    if (token == null) {
      _profileToken = null;
      _profileFuture = null;
      return null;
    }

    if (_profileToken != token) {
      _profileToken = token;
      _profileFuture = context.read<ApiClient>().getUserProfile(token: token);
    }

    return _profileFuture;
  }

  Future<void> _openCompare() async {
    final loggedIn = await ensureLoggedIn(context);
    if (!loggedIn || !mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.compare);
  }

  Future<void> _openRecipeDiscover() async {
    final loggedIn = await ensureLoggedIn(context);
    if (!loggedIn || !mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.recipeDiscover);
  }

  Future<void> _openPantry() async {
    final loggedIn = await ensureLoggedIn(context);
    if (!loggedIn || !mounted) return;
    await Navigator.of(context).pushNamed(AppRoutes.ingredients);
  }

  Future<void> _openProductDiscover({bool openScanner = false}) async {
    await Navigator.of(context)
        .pushNamed(AppRoutes.productDiscover, arguments: openScanner);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final isLoggedIn = authState.isLoggedIn;
    final profileFuture = isLoggedIn ? _profileForToken(authState.token) : null;

    final colorScheme = Theme.of(context).colorScheme;
    final accents = Theme.of(context).extension<HefAccentColors>()!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'HEF',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        titleSpacing: 16,
        toolbarHeight: 56,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,

        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode_outlined),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode_outlined),
                ),
              ],
              selected: {widget.themeMode},
              onSelectionChanged: (selection) {
                widget.onThemeModeChanged(selection.first);
              },
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLoggedIn) ...[
                    FutureBuilder<User>(
                      future: profileFuture,
                      builder: (context, snapshot) => Text(
                        snapshot.hasData
                            ? 'Welcome back, ${snapshot.data!.username}!'
                            : 'Welcome back!',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: accents.orange,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 20 / 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/hef-logo-icon.png',
                        width: 48,
                        height: 51,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Healthy Eco Foody',
                            maxLines: 1,
                            softWrap: false,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  height: 36 / 28,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Your one stop shop to make food choices that are healthier, both for you and the planet!',
                    textAlign: TextAlign.justify,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(height: 24 / 16),
                  ),
                  const SizedBox(height: 16),
                  Image.asset(
                    'assets/images/food-graphic.png',
                    width: double.infinity,
                    height: 326,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Explore Our Tools',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 28 / 22,
              ),
            ),

            const SizedBox(height: 16),

            ToolCard(
              imagePath: 'assets/images/tools-search.png',
              title: 'Search & Compare Your Product’s Eco Scores',
              description:
                  'Find products and compare their eco scores to make better '
                  'choices for a healthier, sustainable lifestyle.',
              accentColor: accents.yellow,
              onTap: _openCompare,
            ),

            const SizedBox(height: 16),

            ToolCard(
              imagePath: 'assets/images/tools-barcode.png',
              title: 'Scan Your Product’s Barcode',
              description: 'Scan the barcode on your product to find its nutrition score.',
              accentColor: accents.blue,
              onTap: () => _openProductDiscover(openScanner: true),
            ),

            const SizedBox(height: 16),

            ToolCard(
              imagePath: 'assets/images/tools-analyze.png',
              title: 'Analyze Your Recipe',
              description:
                  'Submit your recipe and analyze its overall nutritional '
                  'value and sustainability.',
              accentColor: accents.green,
              onTap: _openRecipeDiscover,
            ),

            const SizedBox(height: 16),

            ToolCard(
              imagePath: 'assets/images/tools-pantry.png',
              title: 'Inventorize Your Home Pantry',
              description:
                  'Keep track of food products within your home pantry and '
                  'their expiration dates to make sure nothing ever goes to waste.',
              accentColor: accents.pink,
              onTap: _openPantry,
            ),
          ],
        ),
      ),

      bottomNavigationBar: Material(
        color: colorScheme.secondaryContainer,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                _BottomNavItem(
                  icon: Icons.home_outlined,
                  label: 'Discover',
                  onTap: () => _openProductDiscover(),
                ),
                _BottomNavItem(
                  icon: Icons.search,
                  label: 'Compare',
                  onTap: _openCompare,
                ),
                _BottomNavItem(
                  icon: Icons.menu_book,
                  label: 'Recipes',
                  onTap: _openRecipeDiscover,
                ),
                _BottomNavItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'Pantry',
                  onTap: _openPantry,
                ),
                _BottomNavItem(
                  icon: isLoggedIn ? Icons.person_outline : Icons.login,
                  label: isLoggedIn ? 'Profile' : 'Login',
                  onTap: () async {
                    if (!context.read<AuthState>().isLoggedIn) {
                      final loggedIn = await ensureLoggedIn(context);
                      if (!loggedIn || !context.mounted) return;
                    }

                    Navigator.of(context).pushNamed(AppRoutes.profile);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: colorScheme.onSurfaceVariant),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ToolCard extends StatelessWidget {
  const ToolCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.onTap,
  });

  final String imagePath;
  final String title;
  final String description;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: accentColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Image.asset(imagePath, fit: BoxFit.contain),
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Text(
                description,
                style: textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
