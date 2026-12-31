import 'package:material_ui/material_ui.dart';

/// Reusable animated heart icon button for favouriting ingredients or swaps.
class FavouriteIconButton extends StatelessWidget {
  const FavouriteIconButton({
    super.key,
    required this.isFavourite,
    required this.onPressed,
    this.size = 22,
    this.tooltip,
  });

  final bool isFavourite;
  final VoidCallback onPressed;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip:
          tooltip ??
          (isFavourite ? 'Remove from favourites' : 'Add to favourites'),
      onPressed: onPressed,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFavourite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          key: ValueKey<bool>(isFavourite),
          size: size,
          color: isFavourite
              ? colorScheme.secondary
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
