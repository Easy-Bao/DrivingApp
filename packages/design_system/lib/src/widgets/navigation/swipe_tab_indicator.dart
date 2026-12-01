import 'package:material_ui/material_ui.dart';

/// A single capsule follows the page. Its leading edge moves first and its
/// trailing edge catches up, deforming the indicator without moving the tabs.
class const SwipeActiveTabIndicator({
  super.key,
  required this.pagePosition,
  required this.itemCount,
  required this.color,
  this.borderRadius = const BorderRadius.all(Radius.circular(25)),
  this.horizontalInset = defaultHorizontalInset,
  this.verticalInset = defaultVerticalInset,
  this.capsuleKeyPrefix,
}) extends StatelessWidget {
  static const defaultHorizontalInset = 3.0;
  static const defaultVerticalInset = 3.0;
  static const _verticalSqueezeFactor = 0.32;

  final double pagePosition;
  final int itemCount;
  final Color color;
  final BorderRadius borderRadius;
  final double horizontalInset;
  final double verticalInset;
  final String? capsuleKeyPrefix;

  this : assert(itemCount > 0);

  static double selectionProgress(double pagePosition, int index) {
    final safePagePosition = pagePosition.isFinite ? pagePosition : 0.0;
    final progress = 1 - (safePagePosition - index).abs();
    return progress.clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final destinationWidth = constraints.maxWidth / itemCount;
        final restingWidth = destinationWidth - horizontalInset * 2;
        final restingHeight = constraints.maxHeight - verticalInset * 2;
        if (restingWidth <= 0 || restingHeight <= 0) {
          return const SizedBox.shrink();
        }

        final position = pagePosition.isFinite
            ? pagePosition.clamp(0.0, (itemCount - 1).toDouble())
            : 0.0;
        final fraction = position - position.floor();
        final stretch = fraction * (1 - fraction);
        final inset =
            verticalInset + restingHeight * stretch * _verticalSqueezeFactor;
        final keyPrefix = capsuleKeyPrefix;

        return Stack(
          fit: StackFit.expand,
          children: [
            PositionedDirectional(
              start: (position - stretch) * destinationWidth + horizontalInset,
              top: inset,
              bottom: inset,
              width: restingWidth + 2 * stretch * destinationWidth,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: keyPrefix == null
                      ? null
                      : ValueKey<String>('$keyPrefix-capsule'),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: borderRadius,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
