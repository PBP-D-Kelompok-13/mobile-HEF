import 'dart:math';

import 'package:hef_mobile/models/user.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _avatarAssets = [
    'assets/images/avatar-1.png',
    'assets/images/avatar-2.png',
    'assets/images/avatar-3.png',
  ];

  late Future<User> _userFuture;
  late final String _avatarAsset;

  @override
  void initState() {
    super.initState();
    _avatarAsset = _avatarAssets[Random().nextInt(_avatarAssets.length)];
    _userFuture = _fetchUser();
  }

  Future<User> _fetchUser() {
    final token = context.read<AuthState>().token!;
    return context.read<ApiClient>().getUserProfile(token: token);
  }

  Future<void> _reload() async {
    final future = _fetchUser();
    setState(() => _userFuture = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder displays the request error; RefreshIndicator can finish.
    }
  }

  Future<bool> _confirmAccountAction({required bool deleting}) async {
    final colors = Theme.of(context).colorScheme;
    final accents = Theme.of(context).extension<HefAccentColors>()!;
    final textTheme = Theme.of(context).textTheme;
    final title = deleting
        ? 'Are you sure you want to delete your account?'
        : 'Are you sure you want to deactivate your account?';

    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            title: Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            buttonPadding: EdgeInsets.zero,
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'No, take me back!',
                      style: const TextStyle(
                        fontFamily: 'SourceSans3',
                        fontSize: 14,
                      ).copyWith(color: colors.primary),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accents.orange,
                      foregroundColor: colors.onSurface,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: const Text("Yes, I'm sure"),
                  ),
                ],
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _runAccountAction({required bool deleting}) async {
    final confirmed = await _confirmAccountAction(deleting: deleting);
    if (!confirmed || !mounted) return;

    final auth = context.read<AuthState>();
    final token = auth.token;
    if (token == null) return;

    try {
      final apiClient = context.read<ApiClient>();
      if (deleting) {
        await apiClient.deleteAccount(token: token);
      } else {
        await apiClient.deactivateAccount(token: token);
      }

      if (!mounted) return;
      auth.clearSession();
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.userMessage)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not connect. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your Profile')),
      body: FutureBuilder<User>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _refreshable(
              child: const Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            final error = snapshot.error;
            final errorMessage = error is ApiException
                ? error.userMessage
                : 'Could not load your profile. Please try again.';
            return _refreshable(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final user = snapshot.data;
          if (user == null) {
            return _refreshable(
              child: const Center(child: Text('No user data available')),
            );
          }

          return _refreshable(child: _profileContent(user));
        },
      ),
    );
  }

  Widget _refreshable({required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: max(0, constraints.maxHeight - 40),
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileContent(User user) {
    final colors = Theme.of(context).colorScheme;
    final accents = Theme.of(context).extension<HefAccentColors>()!;
    final date = user.dateOfBirth;
    final dateText =
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(
          username: user.username,
          avatarAsset: _avatarAsset,
          onEditPressed: () {},
        ),
        const SizedBox(height: 16),
        _AccountDetailCard(label: 'Email', value: user.email),
        const SizedBox(height: 8),
        const _AccountDetailCard(label: 'Password', value: '••••••••••••'),
        const SizedBox(height: 8),
        _AccountDetailCard(label: 'Date Of Birth', value: dateText),
        const SizedBox(height: 16),
        _ProfileSectionCard(
          title: 'Product Search History',
          backgroundColor: accents.green,
          contentHeight: 168,
        ),
        const SizedBox(height: 16),
        _ProfileSectionCard(
          title: 'Your Pantry',
          backgroundColor: accents.yellow,
          contentHeight: 224,
        ),
        const SizedBox(height: 16),
        _ProfileSectionCard(
          title: 'Saved Recipes',
          backgroundColor: accents.pink,
          contentHeight: 224,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: () => _runAccountAction(deleting: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: accents.orange,
              foregroundColor: colors.onSurface,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: const Text('Delete Account'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: () => _runAccountAction(deleting: false),
            style: ElevatedButton.styleFrom(
              backgroundColor: accents.orange,
              foregroundColor: colors.onSurface,
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: const Text('Deactivate Account'),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () async {
            await context.read<AuthState>().logout();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.home,
              (route) => false,
            );
          },
          icon: const Icon(Icons.logout, size: 16),
          label: const Text('Logout'),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.primary,
            minimumSize: const Size.fromHeight(48),
            side: BorderSide(color: colors.primary),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontFamily: 'SourceSans3',
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.username,
    required this.avatarAsset,
    required this.onEditPressed,
  });

  final String username;
  final String avatarAsset;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipOval(
          child: Image.asset(
            avatarAsset,
            width: 157,
            height: 157,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                username,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  height: 32 / 24,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                onPressed: onEditPressed,
                tooltip: 'Edit profile',
                padding: EdgeInsets.zero,
                icon: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountDetailCard extends StatelessWidget {
  const _AccountDetailCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outline),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colors.onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 20 / 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: colors.onSurface,
              fontSize: 16,
              height: 24 / 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSectionCard extends StatelessWidget {
  const _ProfileSectionCard({
    required this.title,
    required this.backgroundColor,
    required this.contentHeight,
  });

  final String title;
  final Color backgroundColor;
  final double contentHeight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 24 / 18,
            ),
          ),
          SizedBox(
            height: contentHeight,
            child: Center(
              child: Text(
                'Placeholder',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
