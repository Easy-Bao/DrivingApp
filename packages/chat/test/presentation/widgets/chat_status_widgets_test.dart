import 'package:chat/src/presentation/bloc/chat_state.dart';
import 'package:chat/src/presentation/widgets/chat_status_widgets.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpEmptyState(WidgetTester tester, ChatState state) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: ChatEmptyState(state: state, onRetry: () {}),
          ),
        ),
      );

  for (final (label, state) in [
    ('connecting', const ChatState(isConnecting: true)),
    ('loading history', const ChatState(isLoadingHistory: true)),
  ]) {
    testWidgets('shows message skeletons instead of a spinner while $label', (
      tester,
    ) async {
      await pumpEmptyState(tester, state);

      expect(
        find.byKey(const ValueKey<String>('chat-messages-loading-skeleton')),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Loading messages'), findsOneWidget);
    });
  }

  testWidgets('shows the offline picture when the connection is lost', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: AppNetworkStatusScope(
          isUnavailable: true,
          child: Scaffold(
            body: ChatEmptyState(
              state: const ChatState(
                errorMessage: 'Check your internet and try again.',
              ),
              onRetry: () {},
            ),
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<AppIllustrationPicture>(find.byType(AppIllustrationPicture))
          .illustration,
      AppIllustration.offline,
    );
    expect(find.text('Check your internet and try again.'), findsOneWidget);
    expect(find.text('No messages yet'), findsNothing);
  });

  testWidgets('drops the skeleton once the conversation is ready', (
    tester,
  ) async {
    await pumpEmptyState(tester, const ChatState());

    expect(
      find.byKey(const ValueKey<String>('chat-messages-loading-skeleton')),
      findsNothing,
    );
  });
}
