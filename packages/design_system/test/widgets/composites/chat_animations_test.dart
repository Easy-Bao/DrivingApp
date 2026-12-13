import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('typing indicator renders and animates three dots', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppChatTypingIndicator(
          bubbleColor: Colors.white,
          dotColor: Colors.black,
          semanticLabel: 'Passenger is typing',
        ),
      ),
    );

    expect(find.bySemanticsLabel('Passenger is typing'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('app-chat-typing-dot-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('app-chat-typing-dot-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('app-chat-typing-dot-2')),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 180));
    expect(find.byType(AnimatedBuilder), findsNWidgets(3));
  });

  testWidgets('delivered message transition enters only when enabled', (
    tester,
  ) async {
    var animate = false;

    Widget buildMessage() {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: AppChatMessageTransition(
          key: const ValueKey<String>('delivered-message'),
          animate: animate,
          isOutgoing: true,
          child: const Text('Delivered'),
        ),
      );
    }

    await tester.pumpWidget(buildMessage());
    expect(find.text('Delivered'), findsOneWidget);

    animate = true;
    await tester.pumpWidget(buildMessage());
    await tester.pump();

    final transition = tester.widget<FadeTransition>(
      find.byType(FadeTransition),
    );
    expect(transition.opacity.value, lessThan(1));

    await tester.pump(AppChatMessageTransition.defaultDuration);
    final completedTransition = tester.widget<FadeTransition>(
      find.byType(FadeTransition),
    );
    expect(completedTransition.opacity.value, closeTo(1, 0.001));
  });

  testWidgets('delivery status changes animate in place', (tester) async {
    var delivered = false;

    Widget buildStatus() {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: AppChatDeliveryIndicator(
          isSending: !delivered,
          isDelivered: delivered,
          isFailed: false,
          color: Colors.black,
        ),
      );
    }

    await tester.pumpWidget(buildStatus());
    expect(find.byIcon(AppIcons.clock), findsOneWidget);
    expect(find.bySemanticsLabel('Sending'), findsOneWidget);

    delivered = true;
    await tester.pumpWidget(buildStatus());
    await tester.pump(const Duration(milliseconds: 110));
    expect(find.byIcon(AppIcons.checkDouble), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 110));
    expect(find.bySemanticsLabel('Seen'), findsOneWidget);
  });

  testWidgets('distinguishes delivered from seen and non-retryable failure', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppChatDeliveryIndicator(
          isSending: false,
          isDelivered: true,
          isSeen: false,
          isFailed: false,
          color: Colors.grey,
        ),
      ),
    );
    expect(find.byIcon(AppIcons.checkDouble), findsOneWidget);
    expect(find.bySemanticsLabel('Delivered'), findsOneWidget);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppChatDeliveryIndicator(
          isSending: false,
          isDelivered: false,
          isFailed: true,
          canRetry: false,
          color: Colors.red,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(AppIcons.alertCircle), findsOneWidget);
    expect(find.bySemanticsLabel('Not delivered'), findsOneWidget);
  });
}
