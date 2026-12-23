import 'package:design_system/design_system.dart';
import 'package:maps/src/presentation/map_stage.dart';
import 'package:material_ui/material_ui.dart';

/// Shown in place of a map that did not load or has nothing to show.
class MapUnavailableView extends StatelessWidget {
  const MapUnavailableView({super.key, this.message, this.onRetry});

  static const _fullHeight = 264.0;
  static const _compactPictureHeight = 52.0;

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isOffline = AppNetworkStatusScope.isUnavailableOf(context);
    final title = isOffline ? 'No internet connection' : 'Map unavailable';
    final message = isOffline
        ? 'The map will load when you are back online.'
        : this.message ?? 'The map did not load. Please try again.';
    final onRetry = this.onRetry;
    return _VisibleMapArea(
      builder: (context, height) {
        if (height >= MediaQuery.textScalerOf(context).scale(_fullHeight)) {
          return AppEmptyView(
            illustration: AppIllustration.mapUnavailable,
            title: title,
            message: message,
            actionLabel: onRetry == null ? null : 'Retry',
            onAction: onRetry,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          );
        }
        return Center(
          child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppIllustrationPicture(
                  AppIllustration.mapUnavailable,
                  height: _compactPictureHeight,
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: context.textStyles.titleSmall?.copyWith(
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    style: AppQuietInteraction.textButtonStyle(
                      context.colorScheme,
                    ),
                    child: const Text('Retry'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MapLoadingView extends StatelessWidget {
  const MapLoadingView({super.key});

  @override
  Widget build(BuildContext context) => _VisibleMapArea(
    builder: (context, _) => Center(
      child: SingleChildScrollView(
        primary: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Loading map…',
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VisibleMapArea extends StatelessWidget {
  const _VisibleMapArea({required this.builder});

  static const _smallestFullMap = 320.0;
  static const _controlsHeight = 72.0;

  final Widget Function(BuildContext context, double height) builder;

  @override
  Widget build(BuildContext context) {
    final stage = MapStage.maybeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final mapHeight = constraints.maxHeight;
        if (mapHeight < _smallestFullMap) return builder(context, mapHeight);
        final top = MediaQuery.paddingOf(context).top + _controlsHeight;
        return ValueListenableBuilder(
          valueListenable:
              stage?.sheetHeight ?? const AlwaysStoppedAnimation(0.0),
          builder: (context, sheetHeight, _) {
            final bottom = sheetHeight > 0 ? sheetHeight : top;
            final height = (mapHeight - top - bottom).clamp(0.0, mapHeight);
            return Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: top),
                child: SizedBox(
                  width: double.infinity,
                  height: height,
                  child: builder(context, height),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
