import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Displays a participant-authorized picture without exposing storage URLs.
///
/// [load] may return bytes synchronously when they are already cached, so a
/// picture that was just sent or seen draws on its first frame.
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 260),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        pageBuilder: (_, animation, _) => FadeTransition(
          opacity: animation,
          child: _ChatPictureViewer(bytes: bytes, heroTag: widget.heroTag),
        ),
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
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: child,
          );
        },
        errorBuilder: (_, _, _) => ColoredBox(
          color: colors.surfaceContainerHighest,
          child: const Center(child: Text('Picture unavailable')),
        ),
      );
      final heroTag = widget.heroTag;
      if (heroTag != null) image = Hero(tag: heroTag, child: image);
      content = Semantics(
        label: 'Picture. Tap to enlarge',
        button: true,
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
            const ColoredBox(
              color: Color(0x47000000),
              child: Center(
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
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
              padding: const EdgeInsets.all(8),
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black45,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
