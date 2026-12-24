import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const IncomingRequestPeopleCard({
  super.key,
  required this.people,
  required this.peopleOnBoard,
}) extends StatelessWidget {
  final int people;
  final int peopleOnBoard;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final free = seatsLeftAfter(peopleOnBoard + people);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.md,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    people == 1 ? '1 person' : '$people people',
                    style: textStyles.titleLarge?.tabular.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    switch (free) {
                      0 when people == 1 => 'Fills your last seat',
                      0 => 'Fills your last seats',
                      1 => '1 seat free after pickup',
                      _ => '$free seats free after pickup',
                    },
                    style: textStyles.bodyMedium?.tabular.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ExcludeSemantics(
              child: _Seats(people: people, peopleOnBoard: peopleOnBoard),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Seats({required this.people, required this.peopleOnBoard})
    extends StatelessWidget {
  static const _size = 16.0;
  static const _stagger = 0.2;

  final int people;
  final int peopleOnBoard;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.resolveDuration(context, AppMotion.sheet),
      builder: (context, progress, _) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          for (var seat = 0; seat < seatsPerDriver; seat++)
            Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _fill(colorScheme, seat, progress),
                border: seat < peopleOnBoard + people
                    ? null
                    : Border.all(color: colorScheme.outline, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }

  Color? _fill(ColorScheme colorScheme, int seat, double progress) {
    if (seat < peopleOnBoard) return colorScheme.outline;
    final place = seat - peopleOnBoard;
    if (place >= people) return null;
    final start = (place * _stagger).clamp(0.0, 0.5);
    return Color.lerp(
      colorScheme.outlineVariant,
      colorScheme.primary,
      Interval(start, 1, curve: AppMotion.easeOut).transform(progress),
    );
  }
}
