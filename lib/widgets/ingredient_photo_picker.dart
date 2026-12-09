import 'package:hef_mobile/models/ingredient.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the user choose an image. Returns null when they cancel.
typedef PickIngredientPhoto = Future<IngredientPhoto?> Function();

Future<IngredientPhoto?> pickIngredientPhotoFromGallery() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
  );
  if (file == null) return null;
  return IngredientPhoto(
    bytes: await file.readAsBytes(),
    fileName: file.name,
    subtype: IngredientPhoto.subtypeFor(file.name, file.mimeType),
  );
}

/// Preview + Choose/Change/Remove buttons for an ingredient photo.
///
/// Controlled: shows [photo] (newly chosen) or, if none, [existingImageUrl].
class IngredientPhotoPicker extends StatelessWidget {
  const IngredientPhotoPicker({
    required this.photo,
    required this.existingImageUrl,
    required this.onPicked,
    required this.onRemoved,
    this.pickPhoto,
    super.key,
  });

  final IngredientPhoto? photo;
  final String? existingImageUrl;
  final ValueChanged<IngredientPhoto> onPicked;
  final VoidCallback onRemoved;
  final PickIngredientPhoto? pickPhoto;

  bool get _hasImage =>
      photo != null ||
      (existingImageUrl != null && existingImageUrl!.isNotEmpty);

  Future<void> _choose(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await (pickPhoto ?? pickIngredientPhotoFromGallery)();
      if (picked != null) onPicked(picked);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the photo picker.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      key: const Key('ingredient_photo_picker'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _Preview(photo: photo, url: existingImageUrl),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton(
                key: const Key('ingredient_photo_choose_button'),
                onPressed: () => _choose(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.onSurface,
                  side: BorderSide(color: scheme.outline),
                  minimumSize: const Size(0, 42),
                  shape: const StadiumBorder(),
                ),
                child: Text(_hasImage ? 'Change Photo' : 'Choose Photo'),
              ),
              if (_hasImage)
                TextButton(
                  key: const Key('ingredient_photo_remove_button'),
                  onPressed: onRemoved,
                  child: const Text('Remove Photo'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.photo, required this.url});

  final IngredientPhoto? photo;
  final String? url;

  static const double _size = 96;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Icon(
      Icons.add_photo_alternate_outlined,
      key: const Key('ingredient_photo_placeholder'),
      size: 36,
      color: scheme.onSurfaceVariant,
    );
    Widget fallback(BuildContext _, Object _, StackTrace? _) => placeholder;

    final Widget content;
    if (photo != null) {
      content = Image.memory(
        photo!.bytes,
        key: const Key('ingredient_photo_preview'),
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        errorBuilder: fallback,
      );
    } else if (url != null && url!.isNotEmpty) {
      content = Image.network(
        url!,
        key: const Key('ingredient_photo_preview'),
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        errorBuilder: fallback,
      );
    } else {
      content = placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: _size,
        height: _size,
        color: scheme.surface,
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}
