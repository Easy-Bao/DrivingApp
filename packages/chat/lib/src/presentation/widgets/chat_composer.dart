import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const ChatComposer({
  super.key,
  required this.controller,
  required this.canSendMessage,
  required this.isConnected,
  required this.isSendingImage,
  this.isSendingFromCamera = false,
  this.hintText = 'Message',
  required this.onChanged,
  required this.onSend,
  required this.onCameraPressed,
  required this.onGalleryPressed,
}) extends StatelessWidget {
  static const _motion = Duration(milliseconds: 200);

  final TextEditingController controller;
  final bool canSendMessage;
  final bool isConnected;
  final bool isSendingImage;
  final bool isSendingFromCamera;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onCameraPressed;
  final VoidCallback onGalleryPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final motion = reduceMotion ? Duration.zero : _motion;

    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.canvasColor,
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          // Only the composer rebuilds while typing, not the conversation.
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.trim().isNotEmpty;
              final canSend = canSendMessage && hasText;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AnimatedContainer(
                      duration: motion,
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 44),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: _field(context)),
                          AnimatedSize(
                            duration: motion,
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerRight,
                            child: hasText
                                ? const SizedBox(width: AppSpacing.md)
                                : _photoActions(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _SendButton(
                    enabled: canSend,
                    emphasized: hasText,
                    duration: motion,
                    onPressed: onSend,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context) {
    final colors = context.colorScheme;
    return TextField(
      controller: controller,
      readOnly: !canSendMessage,
      minLines: 1,
      maxLines: 5,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.send,
      style: context.textStyles.bodyLarge?.copyWith(color: colors.onSurface),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        hintText: isConnected ? hintText : 'Reconnecting…',
        hintMaxLines: 1,
        hintStyle: context.textStyles.bodyLarge?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          11,
          AppSpacing.xs,
          11,
        ),
      ),
      onChanged: onChanged,
      onSubmitted: (_) => onSend(),
    );
  }

  Widget _photoActions(BuildContext context) {
    final colors = context.colorScheme;
    final style = AppQuietInteraction.iconButtonStyle(
      colors,
      foregroundColor: colors.onSurfaceVariant,
    );
    final enabled = canSendMessage && !isSendingImage;
    Widget icon(IconData data, {required bool busy}) => busy
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: colors.onSurfaceVariant,
            ),
          )
        : Icon(data, size: 20);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Attach photo file',
          onPressed: enabled ? onGalleryPressed : null,
          style: style,
          icon: icon(
            LucideIcons.image,
            busy: isSendingImage && !isSendingFromCamera,
          ),
        ),
        IconButton(
          tooltip: 'Take photo',
          onPressed: enabled ? onCameraPressed : null,
          style: style,
          icon: icon(
            LucideIcons.camera,
            busy: isSendingImage && isSendingFromCamera,
          ),
        ),
      ],
    );
  }
}

class const _SendButton({
  required this.enabled,
  required this.emphasized,
  required this.duration,
  required this.onPressed,
}) extends StatelessWidget {
  final bool enabled;
  final bool emphasized;
  final Duration duration;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final foreground = emphasized ? colors.onPrimary : colors.onSurfaceVariant;
    return AnimatedScale(
      scale: emphasized ? 1 : 0.86,
      duration: duration,
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        width: AppSize.minimumTouchTarget,
        height: AppSize.minimumTouchTarget,
        decoration: BoxDecoration(
          color: emphasized ? colors.primary : colors.surfaceContainerHigh,
          shape: BoxShape.circle,
        ),
        child: IconButton(
          tooltip: 'Send message',
          onPressed: enabled ? onPressed : null,
          style: AppQuietInteraction.iconButtonStyle(
            colors,
            foregroundColor: foreground,
            overlayBaseColor: colors.onPrimary,
            focusAlpha: 0.16,
          ),
          icon: AnimatedRotation(
            turns: emphasized ? 0 : -0.125,
            duration: duration,
            curve: Curves.easeOutCubic,
            child: Icon(
              LucideIcons.send_horizontal,
              size: 18,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

class const ChatEndedFooter({super.key, this.reasonMessage})
    extends StatelessWidget {
  final String? reasonMessage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final detail = reasonMessage?.trim();
    final hasDetail = detail != null && detail.isNotEmpty;
    return Semantics(
      container: true,
      liveRegion: true,
      child: SafeArea(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            border: Border(
              top: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'This conversation has ended',
                textAlign: TextAlign.center,
                style: context.textStyles.bodyMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (hasDetail) ...[
                const SizedBox(height: 2),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: context.textStyles.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
