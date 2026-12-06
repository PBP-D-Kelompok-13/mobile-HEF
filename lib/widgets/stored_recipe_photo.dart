import 'dart:typed_data';

import 'package:hef_mobile/services/api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class StoredRecipePhoto extends StatefulWidget {
  const StoredRecipePhoto({
    super.key,
    required this.id,
    required this.token,
    required this.height,
  });

  final int id;
  final String token;
  final double height;

  @override
  State<StoredRecipePhoto> createState() => _StoredRecipePhotoState();
}

class _StoredRecipePhotoState extends State<StoredRecipePhoto> {
  late Future<Uint8List> _photo;

  @override
  void initState() {
    super.initState();
    _photo = _load();
  }

  @override
  void didUpdateWidget(covariant StoredRecipePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.token != widget.token) {
      _photo = _load();
    }
  }

  Future<Uint8List> _load() => context.read<ApiClient>().getSavedRecipePhoto(
    token: widget.token,
    id: widget.id,
  );

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).colorScheme.secondaryContainer;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: double.infinity,
        height: widget.height,
        child: ColoredBox(
          color: background,
          child: FutureBuilder<Uint8List>(
            future: _photo,
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return Image.memory(
                  snapshot.requireData,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Center(child: Text('Photo unavailable')),
                );
              }
              if (snapshot.hasError) {
                return const Center(child: Text('Photo unavailable'));
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ),
    );
  }
}
