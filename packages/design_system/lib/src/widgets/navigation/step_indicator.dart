import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

typedef AppStep = ({String label, IconData icon});

class const AppStepIndicator({
  super.key,
  required this.steps,
  required this.currentIndex,
}) extends StatelessWidget {
  final List<AppStep> steps;
  final int currentIndex;

  this : assert(currentIndex >= 0 && currentIndex < steps.length);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label:
        'Step ${currentIndex + 1} of ${steps.length}: '
        '${steps[currentIndex].label}',
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, step) in steps.indexed)
          Expanded(
            child: _Step(
              step: step,
              isDone: index < currentIndex,
              isCurrent: index == currentIndex,
              isFirst: index == 0,
              isLast: index == steps.length - 1,
            ),
          ),
      ],
    ),
  );
}

class const _Step({
  required this.step,
  required this.isDone,
  required this.isCurrent,
  required this.isFirst,
  required this.isLast,
}) extends StatelessWidget {
  final AppStep step;
  final bool isDone;
  final bool isCurrent;
  final bool isFirst;
  final bool isLast;

  static const _circleSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final isReached = isDone || isCurrent;
    Widget line({required bool isHidden, required bool isActive}) => Expanded(
      child: isHidden
          ? const SizedBox.shrink()
          : CustomPaint(
              size: const Size.fromHeight(_circleSize),
              painter: _DottedLinePainter(
                isActive ? colors.primary : colors.outline,
              ),
            ),
    );
    return Column(
      children: [
        Row(
          children: [
            line(isHidden: isFirst, isActive: isReached),
            AnimatedContainer(
              duration: AppMotion.resolveDuration(context, AppMotion.standard),
              curve: AppMotion.easeOut,
              width: _circleSize,
              height: _circleSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isReached ? colors.primary : colors.surface,
                border: Border.all(
                  color: isReached ? colors.primary : colors.outlineVariant,
                ),
              ),
              child: AppIcon(
                isDone ? AppIcons.check : step.icon,
                size: 20,
                color: isReached ? colors.onPrimary : colors.onSurfaceVariant,
              ),
            ),
            line(isHidden: isLast, isActive: isDone),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          step.label,
          textAlign: TextAlign.center,
          style: context.textStyles.labelMedium?.copyWith(
            color: isReached ? colors.onSurface : colors.onSurfaceVariant,
            fontWeight: isCurrent ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
  }
}

class const _DottedLinePainter(final Color color) extends CustomPainter {
  static const _dotRadius = 1.25;
  static const _spacing = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final count = (size.width / _spacing).floor();
    final start = (size.width - (count - 1) * _spacing) / 2;
    final paint = Paint()..color = color;
    for (var index = 0; index < count; index++) {
      canvas.drawCircle(
        Offset(start + index * _spacing, size.height / 2),
        _dotRadius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DottedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
