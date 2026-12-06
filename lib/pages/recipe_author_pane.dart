import 'dart:async';

import 'package:hef_mobile/models/recipe_author_input.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/models/recipe_result.dart';
import 'package:hef_mobile/models/saved_recipe.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/auth_state.dart';
import 'package:hef_mobile/widgets/recipe_author_form.dart';
import 'package:hef_mobile/widgets/recipe_photo_picker.dart';
import 'package:hef_mobile/widgets/recipe_tabs.dart';
import 'package:hef_mobile/widgets/stored_recipe_photo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class RecipeAuthorPane extends StatefulWidget {
  const RecipeAuthorPane({
    super.key,
    required this.token,
    required this.onSaved,
    this.initial,
    this.onTab,
  });

  final String token;
  final RecipeResult<SavedRecipeSummary>? initial;
  final ValueChanged<RecipeTab>? onTab;
  final ValueChanged<RecipeResult<SavedRecipeSummary>> onSaved;

  @override
  State<RecipeAuthorPane> createState() => _RecipeAuthorPaneState();
}

class _RecipeAuthorPaneState extends State<RecipeAuthorPane> {
  int _formRevision = 0;
  RecipePhotoUpload? _photo;
  bool _removePhoto = false;
  bool _preparingPhoto = false;

  void _clearPhoto() {
    setState(() {
      _photo = null;
      _removePhoto = widget.initial?.recipe.imageUrl != null;
    });
  }

  Future<void> _submit(RecipeAuthorInput input, bool analyze) async {
    final api = context.read<ApiClient>();
    try {
      final recipe = await api.saveAuthoredRecipe(
        token: widget.token,
        id: widget.initial?.recipe.id,
        input: input,
        analyze: analyze,
        photo: _photo,
        removePhoto: _removePhoto,
      );
      if (!mounted) return;
      setState(() {
        _formRevision++;
        _photo = null;
        _removePhoto = false;
      });
      widget.onSaved(recipe);
    } on ApiException catch (error) {
      if (mounted && error.statusCode == 401) {
        final auth = context.read<AuthState>();
        if (auth.token == widget.token) auth.clearSession();
      }
      throw _RecipeAuthorFailure(switch (error.statusCode) {
        401 => 'Sign in again to save your recipe.',
        404 => 'This recipe is no longer available.',
        413 =>
          'The server rejected the photo size. Choose a smaller JPG or PNG.',
        409 => 'This recipe changed. Reopen it before editing again.',
        502 => 'Spoonacular is unavailable. Try again or save as a draft.',
        _ => error.userMessage,
      });
    } on TimeoutException {
      throw const _RecipeAuthorFailure(
        'Saving took too long. Check Saved before you retry.',
      );
    } catch (_) {
      throw const _RecipeAuthorFailure(
        'Could not save your recipe. Check your connection and try again.',
      );
    }
  }

  Future<Iterable<String>> _suggestions(String query) async {
    try {
      return await context.read<ApiClient>().suggestRecipeIngredients(
        token: widget.token,
        query: query,
      );
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = widget.initial?.recipe;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
          children: [
            Text(
              widget.initial == null ? 'Recipe Analyzer' : 'Edit recipe',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your recipe, then ask Spoonacular to estimate nutrition, health score and dietary labels.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (widget.onTab case final onTab?) ...[
              const SizedBox(height: 24),
              RecipeTabs(current: RecipeTab.create, onSelect: onTab),
            ],
            const SizedBox(height: 24),
            RecipeAuthorForm(
              key: ValueKey(_formRevision),
              initial: widget.initial,
              onSubmit: _submit,
              onClearPhoto: _clearPhoto,
              preparingPhoto: _preparingPhoto,
              photo: RecipePhotoPicker(
                selected: _photo,
                storedPreview:
                    initial != null && initial.imageUrl != null && !_removePhoto
                    ? StoredRecipePhoto(
                        id: initial.id,
                        token: widget.token,
                        height: 136,
                      )
                    : null,
                onPicked: (photo) => setState(() {
                  _photo = photo;
                  _removePhoto = false;
                }),
                onRemove: _clearPhoto,
                onPreparingChanged: (busy) =>
                    setState(() => _preparingPhoto = busy),
              ),
              suggestions: _suggestions,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeAuthorFailure implements Exception {
  const _RecipeAuthorFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
