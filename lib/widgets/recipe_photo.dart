import 'package:material_ui/material_ui.dart';

class RecipePhoto extends StatelessWidget {
  const RecipePhoto({
    super.key,
    required this.imageUrl,
    required this.height,
    this.radius = 14,
  });

  final String? imageUrl;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(imageUrl ?? '');
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child:
              url != null &&
                  url.host.isNotEmpty &&
                  (url.scheme == 'https' || url.scheme == 'http')
              ? Image.network(
                  url.toString(),
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
