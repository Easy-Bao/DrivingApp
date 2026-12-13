import 'dart:async';
import 'dart:typed_data';

import 'package:design_system/src/theme/theme_context.dart';
import 'package:design_system/src/tokens/app_icons.dart';
import 'package:design_system/src/tokens/motion.dart';
import 'package:design_system/src/tokens/palette.dart';
import 'package:design_system/src/tokens/spacing.dart';
import 'package:design_system/src/transitions/page_transition.dart';
import 'package:design_system/src/widgets/iconography/app_icon.dart';
import 'package:material_ui/material_ui.dart';

class ChatPicture extends StatefulWidget {
  const ChatPicture({
    super.key,
    required this.load,
    this.heroTag,
    this.isSending = false,
  });

  static const size = Size(220, 180);

  final FutureOr<Uint8List> Function() load;
  final Object? heroTag;
  final bool isSending;

  @override
  State<ChatPicture> createState() => _ChatPictureState();
}

class _ChatPictureState extends State<ChatPicture> {
  Uint8List? _bytes;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final FutureOr<Uint8List> result;
    try {
      result = widget.load();
    } catch (_) {
      _failed = true;
      return;
    }
    if (result is Uint8List) {
      _bytes = result;
      return;
    }
    unawaited(
      result.then(
        (bytes) {
          if (mounted) setState(() => _bytes = bytes);
        },
        onError: (Object _) {
          if (mounted) setState(() => _failed = true);
        },
      ),
    );
  }

  void _retry() {
    setState(() => _failed = false);
    _load();
  }

  Future<void> _open(Uint8List bytes) {
    final reduceMotion = AppMotion.reduceMotion(context);
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: AppPalette.gray950,
        transitionDuration: reduceMotion ? Duration.zero : AppMotion.standard,
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : AppMotion.medium,
        pageBuilder: (_, animation, _) {
          if (reduceMotion) {
            return _ChatPictureViewer(bytes: bytes, heroTag: widget.heroTag);
          }
          final curved = cachedRouteTransitionCurve(animation);
          return FadeTransition(
            opacity: curved,
            child: _ChatPictureViewer(bytes: bytes, heroTag: widget.heroTag),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bytes = _bytes;
    final Widget content;
    if (_failed) {
      content = Material(
        color: colors.surfaceContainerHighest,
        child: InkWell(
          onTap: _retry,
          child: Center(
            child: Text(
              'Tap to retry',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ),
      );
    } else if (bytes == null) {
      content = ColoredBox(color: colors.surfaceContainerHighest);
    } else {
      Widget image = Image.memory(
        bytes,
        fit: BoxFit.cover,
        cacheWidth: 660,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded) return child;
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppMotion.resolveDuration(context, AppMotion.fast),
            curve: AppMotion.easeOut,
            child: child,
          );
        },
        errorBuilder: (context, _, _) => ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Center(
            child: Text(
              'Picture unavailable',
              style: context.textStyles.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
      final heroTag = widget.heroTag;
      if (heroTag != null) image = Hero(tag: heroTag, child: image);
      content = Semantics(
        label: widget.isSending ? 'Sending picture' : 'Picture. Tap to enlarge',
        button: !widget.isSending,
        enabled: !widget.isSending,
        child: GestureDetector(
          onTap: widget.isSending ? null : () => unawaited(_open(bytes)),
          child: image,
        ),
      );
    }

    return SizedBox.fromSize(
      size: ChatPicture.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: colors.surfaceContainerHighest, child: content),
          if (widget.isSending)
            ColoredBox(
              color: colors.scrim.withValues(alpha: 0.28),
              child: const Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppPalette.white,
                    semanticsLabel: 'Sending picture',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChatPictureViewer extends StatelessWidget {
  const _ChatPictureViewer({required this.bytes, this.heroTag});

  final Uint8List bytes;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.memory(bytes, fit: BoxFit.contain);
    final tag = heroTag;
    if (tag != null) image = Hero(tag: tag, child: image);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(maxScale: 5, child: Center(child: image)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                  backgroundColor: context.colorScheme.scrim,
                  foregroundColor: AppPalette.white,
                ),
                icon: const AppIcon(AppIcons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
