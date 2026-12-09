import 'dart:math';

import 'package:hef_mobile/models/user.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/routes.dart';
import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:hef_mobile/widgets/profile_saved_recipes_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _profileFormKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dateOfBirthController = TextEditingController();

  static const _avatarAssets = [
    'assets/images/avatar-1.png',
    'assets/images/avatar-2.png',
    'assets/images/avatar-3.png',
  ];

  late Future<User> _userFuture;
  late final String _avatarAsset;
  DateTime? _editDateOfBirth;
  bool _isEditingProfile = false;
  bool _isSavingProfile = false;

  @override
  void initState() {
    super.initState();
    _avatarAsset = _avatarAssets[Random().nextInt(_avatarAssets.length)];
    _userFuture = _fetchUser();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _dateOfBirthController.dispose();
    super.dispose();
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

  void _startEditingProfile(User user) {
    _usernameController.text = user.username;
    _emailController.text = user.email;
    _editDateOfBirth = user.dateOfBirth;
    _dateOfBirthController.text = _formatEditDate(user.dateOfBirth);
    setState(() => _isEditingProfile = true);
  }

  String _formatEditDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';

  String _formatApiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _pickEditDate() async {
    final now = DateTime.now();
    final currentDate = DateTime(now.year, now.month, now.day);
    final selectedDate = _editDateOfBirth;
    final initialDate =
        selectedDate == null || selectedDate.isAfter(currentDate)
        ? currentDate
        : selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900, 1, 1),
      lastDate: currentDate,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _editDateOfBirth = DateTime(picked.year, picked.month, picked.day);
      _dateOfBirthController.text = _formatEditDate(picked);
    });
  }

  void _cancelProfileEdit() {
    setState(() => _isEditingProfile = false);
  }

  Future<void> _saveProfile() async {
    if (!_profileFormKey.currentState!.validate()) return;
    final dateOfBirth = _editDateOfBirth;
    if (dateOfBirth == null) return;

    final token = context.read<AuthState>().token;
    if (token == null) return;

    setState(() => _isSavingProfile = true);
    try {
      await context.read<ApiClient>().updateUserProfile(
        token: token,
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        dateOfBirth: _formatApiDate(dateOfBirth),
      );

      if (!mounted) return;
      setState(() => _isEditingProfile = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
      await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.userMessage)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not connect. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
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
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.userMessage)));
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
                      Text(errorMessage, textAlign: TextAlign.center),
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
          isEditing: _isEditingProfile,
          onEditPressed: _isEditingProfile
              ? _cancelProfileEdit
              : () => _startEditingProfile(user),
        ),
        const SizedBox(height: 16),
        if (_isEditingProfile)
          _ProfileEditForm(
            formKey: _profileFormKey,
            usernameController: _usernameController,
            emailController: _emailController,
            dateOfBirthController: _dateOfBirthController,
            onPickDate: _pickEditDate,
            onSave: _saveProfile,
            onCancel: _cancelProfileEdit,
            isSaving: _isSavingProfile,
          )
        else ...[
          _AccountDetailCard(label: 'Email', value: user.email),
          const SizedBox(height: 8),
          _AccountDetailCard(label: 'Date Of Birth', value: dateText),
        ],
        const SizedBox(height: 8),
        _PasswordCard(
          onChangePassword: () =>
              Navigator.of(context).pushNamed(AppRoutes.changePassword),
        ),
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
        Card(
          child: ListTile(
            leading: const Icon(Icons.compare_arrows),
            title: const Text('Compare Products'),
            subtitle: const Text(
              'Compare Discover products or open your saved comparisons.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.compare),
          ),
        ),
        const SizedBox(height: 16),
        if (context.read<AuthState>().token case final token?)
          ProfileSavedRecipesCard(token: token, backgroundColor: accents.pink),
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
            if (!mounted) return;
            Navigator.of(context)
                .pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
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
    required this.isEditing,
    required this.onEditPressed,
  });

  final String username;
  final String avatarAsset;
  final bool isEditing;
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
                tooltip: isEditing ? 'Cancel profile edit' : 'Edit profile',
                padding: EdgeInsets.zero,
                icon: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isEditing ? Icons.close : Icons.edit_outlined,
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

class _ProfileEditForm extends StatelessWidget {
  const _ProfileEditForm({
    required this.formKey,
    required this.usernameController,
    required this.emailController,
    required this.dateOfBirthController,
    required this.onPickDate,
    required this.onSave,
    required this.onCancel,
    required this.isSaving,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final TextEditingController emailController;
  final TextEditingController dateOfBirthController;
  final VoidCallback onPickDate;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _editField(
            context,
            label: 'Username',
            controller: usernameController,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Username cannot be empty.'
                : null,
          ),
          const SizedBox(height: 16),
          _editField(
            context,
            label: 'Email',
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Email cannot be empty.';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(value.trim())) {
                return 'Enter a valid email address.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _editField(
            context,
            label: 'Date Of Birth',
            controller: dateOfBirthController,
            readOnly: true,
            onTap: onPickDate,
            suffixIcon: const Icon(Icons.calendar_month_outlined),
            validator: (value) => value == null || value.isEmpty
                ? 'Select your date of birth.'
                : null,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: isSaving ? null : onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: colors.surface,
                shape: const StadiumBorder(),
              ),
              child: isSaving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.surface,
                      ),
                    )
                  : const Text('Save'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: isSaving ? null : onCancel,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.secondaryContainer,
                foregroundColor: colors.primary,
                shape: const StadiumBorder(),
              ),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    final colors = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.outline),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: colors.onSurface, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          onTap: onTap,
          validator: validator,
          decoration: InputDecoration(
            filled: true,
            fillColor: colors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            suffixIcon: suffixIcon,
            enabledBorder: border,
            focusedBorder: border.copyWith(
              borderSide: BorderSide(color: colors.primary, width: 1.5),
            ),
            errorBorder: border.copyWith(
              borderSide: BorderSide(color: colors.error),
            ),
            focusedErrorBorder: border.copyWith(
              borderSide: BorderSide(color: colors.error, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordCard extends StatelessWidget {
  const _PasswordCard({required this.onChangePassword});

  final VoidCallback onChangePassword;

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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Password',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 20 / 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '••••••••••••',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: colors.onSurface,
                    fontSize: 16,
                    height: 24 / 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onChangePassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.secondaryContainer,
              foregroundColor: colors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: const Text('Change Password'),
          ),
        ],
      ),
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
