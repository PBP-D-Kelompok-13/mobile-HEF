import 'package:file_selector/file_selector.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/widgets/recipe_ingredient_row.dart';
import 'package:material_ui/material_ui.dart';

class RecipePhotoPicker extends StatefulWidget {
  const RecipePhotoPicker({
    super.key,
    required this.onPicked,
    required this.onRemove,
    this.selected,
    this.storedPreview,
  });

  final RecipePhotoUpload? selected;
  final Widget? storedPreview;
  final ValueChanged<RecipePhotoUpload> onPicked;
  final VoidCallback onRemove;

  @override
  State<RecipePhotoPicker> createState() => _RecipePhotoPickerState();
}

class _RecipePhotoPickerState extends State<RecipePhotoPicker> {
  bool _picking = false;
  String? _error;

  Future<void> _choose() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'JPG or PNG',
            extensions: ['jpg', 'jpeg', 'png'],
            mimeTypes: ['image/jpeg', 'image/png'],
            uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      if (await file.length() > RecipePhotoUpload.maxBytes) {
        throw const FormatException('Choose a JPG or PNG up to 10 MB.');
      }
      final upload = RecipePhotoUpload.fromBytes(await file.readAsBytes());
      if (mounted) widget.onPicked(upload);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not open the selected photo.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasPhoto = widget.selected != null || widget.storedPreview != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.selected case final selected?)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              selected.bytes,
              height: 136,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Text('Photo preview unavailable'),
            ),
          )
        else
          ?widget.storedPreview,
        if (hasPhoto) const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _picking ? null : _choose,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: colors.outline),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            backgroundColor: theme.scaffoldBackgroundColor,
            padding: const EdgeInsets.all(16),
          ),
          child: Row(
            children: [
              SvgPicture.asset('$recipeCreateAssets/upload.svg'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _picking
                          ? 'Opening files…'
                          : (hasPhoto ? 'Replace photo' : 'Upload a photo'),
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      'Optional · JPG or PNG, up to 10 MB',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (hasPhoto)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: widget.onRemove,
              child: const Text('Remove photo'),
            ),
          ),
        if (_error case final error?)
          Text(error, style: TextStyle(color: colors.error)),
      ],
    );
  }
}
