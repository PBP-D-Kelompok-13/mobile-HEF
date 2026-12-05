import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hef_mobile/models/recipe_photo_upload.dart';
import 'package:hef_mobile/widgets/recipe_ingredient_row.dart';
import 'package:material_ui/material_ui.dart';

class RecipePhotoPicker extends StatefulWidget {
  const RecipePhotoPicker({
    super.key,
    required this.onPicked,
    required this.onRemove,
    this.onPreparingChanged,
    this.pickFile,
    this.selected,
    this.storedPreview,
  });

  final RecipePhotoUpload? selected;
  final Widget? storedPreview;
  final ValueChanged<RecipePhotoUpload> onPicked;
  final VoidCallback onRemove;
  final ValueChanged<bool>? onPreparingChanged;
  final Future<XFile?> Function()? pickFile;

  @override
  State<RecipePhotoPicker> createState() => _RecipePhotoPickerState();
}

class _RecipePhotoPickerState extends State<RecipePhotoPicker> {
  bool _picking = false;
  String? _error;

  Future<void> _choose() async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    widget.onPreparingChanged?.call(true);
    try {
      final file = await (widget.pickFile ?? _openPhoto)();
      if (file == null || !mounted) return;
      if (await file.length() > RecipePhotoUpload.maxBytes) {
        throw const FormatException('Choose a JPG or PNG up to 10 MB.');
      }
      final name = file.name.trim();
      final upload = RecipePhotoUpload.fromBytes(
        await file.readAsBytes(),
        displayName: name.isEmpty ? null : name,
      );
      if (mounted) widget.onPicked(upload);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on PlatformException catch (error) {
      debugPrint('Recipe photo picker failed (platform code: ${error.code}).');
      if (mounted) {
        setState(
          () => _error = 'Could not open the selected photo. Choose a JPG or PNG and try again.',
        );
      }
    } on MissingPluginException {
      if (mounted) {
        setState(
          () => _error =
              'The file picker is unavailable. Restart the app and try again.',
        );
      }
    } catch (error) {
      debugPrint('Recipe photo read failed (${error.runtimeType}).');
      if (mounted) {
        setState(
          () => _error =
              'Could not read this photo. Choose a different JPG or PNG.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
        widget.onPreparingChanged?.call(false);
      }
    }
  }

  Future<XFile?> _openPhoto() => openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'JPG or PNG',
        extensions: ['jpg', 'jpeg', 'png'],
        mimeTypes: ['image/jpeg', 'image/png'],
        uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
      ),
    ],
  );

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
        if (widget.selected case final photo?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                '${photo.displayName} · Ready to upload when you save',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
          ),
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
          Semantics(
            liveRegion: true,
            child: Text(error, style: TextStyle(color: colors.error)),
          ),
      ],
    );
  }
}
