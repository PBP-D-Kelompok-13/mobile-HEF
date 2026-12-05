import 'package:material_ui/material_ui.dart';

enum RecipeTab {
  discover('Discover'),
  create('Create'),
  saved('Saved');

  const RecipeTab(this.label);
  final String label;
}

class RecipeTabs extends StatelessWidget {
  const RecipeTabs({super.key, required this.current, required this.onSelect});

  final RecipeTab current;
  final ValueChanged<RecipeTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 16,
      children: [
        for (final tab in RecipeTab.values)
          Semantics(
            selected: tab == current,
            button: true,
            child: InkWell(
              onTap: tab == current ? null : () => onSelect(tab),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 3,
                      color: tab == current
                          ? colors.primary
                          : Colors.transparent,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 9),
                  child: Text(
                    tab.label,
                    style: TextStyle(
                      color: tab == current
                          ? colors.primary
                          : colors.onSurfaceVariant,
                      fontWeight: tab == current
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
