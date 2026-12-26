import 'package:chat/src/presentation/bloc/chat_state.dart';
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const ChatConnectionErrorBanner({
  super.key,
  required this.message,
  required this.onRetry,
}) extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (AppNetworkStatusScope.isUnavailableOf(context)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: AppErrorBanner(message: message, onRetry: onRetry),
    );
  }
}

class const ChatEmptyState({
  super.key,
  required this.state,
  required this.onRetry,
}) extends StatelessWidget {
  final ChatState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    if (state.isConnecting || state.isLoadingHistory) {
      return const ChatMessagesSkeleton();
    }
    if (!state.isAccessDenied && state.errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppEmptyView.maximumWidth,
            ),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIllustrationPicture(AppIllustration.offline),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    onPressed: onRetry,
                    style: AppQuietInteraction.outlinedButtonStyle(context),
                    child: const Text('Try again', textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return AppEmptyView(
      illustration: AppIllustration.messages,
      title: 'No messages yet',
      message: state.isAccessDenied
          ? 'Messages from this trip will appear here.'
          : 'Send a message to start the conversation.',
    );
  }
}

class const ChatMessagesSkeleton({super.key}) extends StatelessWidget {
  static const _bubbles = <(bool, double, double)>[
    (false, 0.62, 44),
    (true, 0.48, 40),
    (false, 0.4, 40),
    (true, 0.66, 60),
    (false, 0.54, 44),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading messages',
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) => Skeletonizer.zone(
            key: const ValueKey<String>('chat-messages-loading-skeleton'),
            child: ListView(
              reverse: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              children: [
                for (final (outgoing, widthFactor, height) in _bubbles)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Align(
                      alignment: outgoing
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Bone(
                        width: constraints.maxWidth * widthFactor,
                        height: height,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.lg),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
