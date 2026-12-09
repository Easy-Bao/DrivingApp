import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

class const ChatComposer({
  super.key,
  required this.controller,
  required this.canSendMessage,
  required this.isConnected,
  required this.isSendingImage,
  this.hintText = 'Message',
  required this.onChanged,
  required this.onSend,
  required this.onCameraPressed,
  required this.onGalleryPressed,
}) extends StatelessWidget {
  final TextEditingController controller;
  final bool canSendMessage;
  final bool isConnected;
  final bool isSendingImage;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onCameraPressed;
  final VoidCallback onGalleryPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final motion = AppMotion.resolveDuration(context, AppMotion.fast);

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
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final hasText = value.text.trim().isNotEmpty;
              final canSend = canSendMessage && hasText;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: _field(context)),
                          AnimatedSize(
                            duration: motion,
                            curve: AppMotion.easeOut,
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
                    emphasized: canSend,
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Attach photo file',
          onPressed: enabled ? onGalleryPressed : null,
          style: style,
          icon: const Icon(LucideIcons.image, size: 20),
        ),
        IconButton(
          tooltip: 'Take photo',
          onPressed: enabled ? onCameraPressed : null,
          style: style,
          icon: const Icon(LucideIcons.camera, size: 20),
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
    return AppPressable(
      enabled: enabled,
      child: AnimatedScale(
        scale: emphasized ? 1.0 : AppMotion.enterScale,
        duration: duration,
        curve: AppMotion.easeOut,
        child: AnimatedContainer(
          duration: duration,
          curve: AppMotion.easeOut,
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
              curve: AppMotion.easeOut,
              child: Icon(
                LucideIcons.send_horizontal,
                size: 18,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const ChatEndedFooter({
  super.key,
  this.reasonMessage,
  this.onContactSupport,
}) extends StatelessWidget {
  final String? reasonMessage;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final detail = reasonMessage?.trim();
    final hasDetail = detail != null && detail.isNotEmpty;
    return Semantics(
      container: true,
      liveRegion: true,
      child: SafeArea(
        top: false,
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
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (onContactSupport case final contactSupport?)
                _ChatSupportPrompt(onContactSupport: contactSupport)
              else if (hasDetail) ...[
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

class const _ChatSupportPrompt({required this.onContactSupport})
    extends StatelessWidget {
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final style = context.textStyles.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Still need help with this trip?', style: style),
        TextButton(
          key: const ValueKey('chat-contact-support'),
          onPressed: onContactSupport,
          style: TextButton.styleFrom(
            foregroundColor: colors.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            minimumSize: const Size(0, AppSize.minimumTouchTarget),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: style?.copyWith(
              fontWeight: FontWeight.w500,
              decoration: TextDecoration.underline,
            ),
          ),
          child: const Text('Contact support'),
        ),
      ],
    );
  }
}
